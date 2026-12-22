require 'test_helper'

class Admin::ResourcesControllerTest < ActionDispatch::IntegrationTest
  PASSWORD = 'secret123'

  setup do
    @admin = create_admin('administrator')
    sign_in @admin
  end

  test '모든 DB 테이블이 관리 화면에 연결되어 있다' do
    managed = AdminResource.all.flat_map do |resource|
      nested = resource.nested.map { |name| resource.model.reflect_on_association(name).klass.table_name }
      [resource.model.table_name, *nested]
    end
    # 로그인 세션 테이블은 관리 화면에서 다루지 않는다
    tables = ActiveRecord::Base.connection.tables - %w[schema_migrations ar_internal_metadata sessions admin_sessions]

    assert_empty tables - managed
  end

  test '모든 테이블의 목록·등록·상세·수정·CSV 화면이 열린다' do
    AdminResource.all.each do |resource|
      record = build_record(resource.model)
      path = "/admin/#{resource.key}"
      pages = [path, "#{path}?q=1&start_date=2020-01-01&end_date=2030-01-01", "#{path}.csv", "#{path}/#{record.id}"]
      pages << "#{path}/new" if resource.allow?(:new)
      pages << "#{path}/#{record.id}/edit" if resource.allow?(:edit)
      pages.each do |page|
        get page
        assert_response :success, page
        assert_no_match(/translation missing/i, response.body, page)
      end
    end
  end

  test '입력 화면의 이름표가 모두 한글로 나온다' do
    AdminResource.all.each do |resource|
      sets = [[resource.model, resource.show_fields]]
      sets += resource.nested.map { |name| [resource.model.reflect_on_association(name).klass, resource.nested_fields(name)] }
      sets.each do |model, fields|
        assert_match(/[가-힣]|FAQ/, model.model_name.human, model.name)
        fields.each { |field| assert_match(/[가-힣]|CID|IP|ID/, model.human_attribute_name(field.name), "#{model.name}.#{field.name}") }
      end
    end
  end

  test '상단 이름을 누르면 본인 정보 화면이 열리고 현재 비밀번호가 맞아야 저장된다' do
    get '/admin'
    assert_select 'a#admin-info[href=?]', '/admins/edit', text: /administrator/
    update = ->(values) { put '/admins', params: { admin: values } }

    update.call(name: '새이름', email: @admin.email, current_password: 'wrong')
    assert_select '.alert-danger', /현재 비밀번호/
    assert_equal 'administrator', @admin.reload.name

    update.call(name: '새이름', email: 'new@example.com', phone: '010-0000-0000', enable: '0', password: '', password_confirmation: '', current_password: PASSWORD)
    assert_redirected_to '/admins/edit'
    assert_equal ['새이름', 'new@example.com', '010-0000-0000', true], @admin.reload.values_at(:name, :email, :phone, :enable)
    assert @admin.authenticate(PASSWORD)

    update.call(name: '새이름', email: 'new@example.com', password: 'changed123', password_confirmation: 'changed123', current_password: PASSWORD)
    follow_redirect!
    assert_response :success
    assert_no_match(/translation missing/i, response.body)
    assert @admin.reload.authenticate('changed123')
  end

  test '본인 사진을 올리고 바꾸고 지운다' do
    image = -> { Rack::Test::UploadedFile.new(Rails.root.join('app/assets/images/flag.png'), 'image/png') }
    save = ->(picture) { put '/admins', params: { admin: { name: @admin.name, email: @admin.email, current_password: PASSWORD, admin_picture_attributes: picture } } }
    2.times do
      save.call(picture: image.call)
      assert_redirected_to '/admins/edit'
      assert_equal 1, AdminPicture.where(admin_id: @admin.id).count
    end
    get '/admins/edit'
    assert_select 'img.admin-profile-avatar'
    text = Rack::Test::UploadedFile.new(StringIO.new('<script>'), 'text/html', original_filename: 'a.html')
    save.call(picture: text)
    assert_select '.alert-danger'
    save.call(_destroy: '1')
    assert_equal 0, AdminPicture.where(admin_id: @admin.id).count
  ensure
    AdminPicture.where(admin_id: @admin.id).destroy_all
  end

  test '모든 권한이 본인 정보 화면을 쓰고, 로그인하지 않으면 볼 수 없다' do
    delete '/admins'
    assert_response :not_found
    assert Admin.exists?(@admin.id)
    %w[reader sponsor cs_manager].each do |role|
      sign_in create_admin(role)
      get '/admins/edit'
      assert_response :success, role
    end
    delete '/admins/logout'
    get '/admins/edit'
    assert_redirected_to '/admins/login'
  end

  test '관리자 등록은 관리자 메뉴에서만 하고 예전 가입 주소는 없다' do
    post '/admin/admins', params: { admin: { name: 'second', email: 'second@example.com', password: PASSWORD, enable: '1' } }
    assert Admin.exists?(email: 'second@example.com')

    sign_in create_admin('reader')
    get '/admin/admins/new'
    assert_response :forbidden

    delete '/admins/logout'
    assert_no_difference('Admin.count') do
      [-> { get '/admins/new' }, -> { get '/admins/cancel' },
       -> { post '/admins', params: { admin: { name: 'x', email: 'x@example.com', password: PASSWORD } } }].each do |request|
        request.call
        assert_response :not_found
      end
    end
    get '/admins/login'
    assert_response :success
  end

  test '예전(Devise) 방식으로 저장된 비밀번호로 로그인하면 새 방식으로 바꿔 저장한다' do
    legacy = BCrypt::Password.create("#{PASSWORD}#{Admin::LEGACY_PEPPER}", cost: BCrypt::Engine::MIN_COST).to_s
    @admin.update_column(:password_digest, legacy)
    delete '/admins/logout'
    post '/admins/login', params: { admin: { email: @admin.email, password: 'wrong' } }
    assert_response :unprocessable_entity
    assert_equal legacy, @admin.reload.password_digest

    post '/admins/login', params: { admin: { email: @admin.email.upcase, password: PASSWORD } }
    assert_redirected_to '/admin'
    assert_not_equal legacy, @admin.reload.password_digest
    assert @admin.authenticate(PASSWORD)
    assert_equal 2, @admin.sign_in_count # setup 의 로그인 + 이번 로그인
  end

  test '하루 동안 쓰지 않은 로그인은 끝난다' do
    get '/admin'
    assert_response :success
    travel(LoginSession::TIMEOUT + 1.minute) do
      get '/admin'
      assert_redirected_to '/admins/login'
    end
    assert_equal 0, AdminSession.where(admin_id: @admin.id).count
  end

  test '등록, 수정, 삭제' do
    post '/admin/sponsors', params: { sponsor: { title: '광고주', flag: '1', ads_count: 99 } }
    sponsor = Sponsor.last
    assert_redirected_to "/admin/sponsors/#{sponsor.id}"
    assert_equal 0, sponsor.ads_count

    patch "/admin/sponsors/#{sponsor.id}", params: { sponsor: { title: '새 이름' } }
    assert_equal '새 이름', sponsor.reload.title

    patch "/admin/sponsors/#{sponsor.id}", params: { sponsor: { title: '' } }
    assert_response :unprocessable_entity

    delete "/admin/sponsors/#{sponsor.id}"
    assert_not Sponsor.exists?(sponsor.id)
  end

  test 'DB 제약을 어기는 값은 입력 오류로 돌려준다' do
    post '/admin/roulette_presents', params: { roulette_present: { title: '선물' } }
    assert_response :unprocessable_entity
    post '/admin/sponsors', params: { sponsor: { title: '가' * 61 } }
    assert_response :unprocessable_entity
  end

  test '공지사항은 내용을 함께 저장한다' do
    post '/admin/notices', params: { notice: { title: '공지', flag: '1', notice_content_attributes: { content: '내용' } } }
    notice = Notice.last
    assert_equal '내용', notice.notice_content.content

    patch "/admin/notices/#{notice.id}", params: { notice: { title: '공지2', notice_content_attributes: { id: notice.id, content: '바뀐 내용' } } }
    assert_equal '바뀐 내용', notice.reload.notice_content.content
    assert_equal 1, NoticeContent.count
  end

  test '광고는 메모·옵션·수량과 등록한 관리자를 함께 저장한다' do
    post '/admin/ads', params: { ad: { title: '광고', ad_type_id: build_record(AdType).id, sponsor_id: build_record(Sponsor).id, agent_id: @admin.id,
                                       ad_memo_attributes: { content: '메모' }, ad_option_attributes: { web_addr: 'http://a.kr' },
                                       ad_state_attributes: { expose_target: 5 } } }
    ad = Ad.last
    assert_redirected_to "/admin/ads/#{ad.id}"
    assert_equal [@admin.id, '메모', 'http://a.kr', 5], [ad.admin_id, ad.ad_memo.content, ad.ad_option.web_addr, ad.ad_state.expose_target]
  end

  test '현금전환 신청은 신청 상품의 금액만큼 포인트를 차감한다' do
    user = build_record(User)
    user.update_column(:point, 1500)
    PointType.insert!({ id: 7, title: '현금전환', amount: 0, created_at: Time.current, updated_at: Time.current }) unless PointType.exists?(7)
    setting = RequestSetting.create!(title: '1000', amount: 1000)
    values = { user_id: user.id, request_setting_id: setting.id, request_type_id: build_record(RequestType).id, bank_id: build_record(Bank).id, account_number: '123' }

    assert_difference('Point.count', 1) { post '/admin/requests', params: { request: values } }
    assert_equal [1000, -1000, 500], [Request.last.amount, Request.last.point.amount, user.reload.point]

    assert_no_difference(['Point.count', 'Request.count']) { post '/admin/requests', params: { request: values.merge(account_number: '') } }

    # 남은 포인트보다 큰 신청은 입력 오류로 돌려준다
    assert_no_difference(['Point.count', 'Request.count']) { post '/admin/requests', params: { request: values } }
    assert_response :unprocessable_entity
    assert_match '포인트가 부족합니다', response.body
  end

  test '회원 비밀번호는 비워 두면 유지되고 화면과 CSV 에 나오지 않는다' do
    user = build_record(User)
    before = user.encrypted_password
    patch "/admin/users/#{user.id}", params: { user: { nickname: '별명', password: '' } }
    assert_equal ['별명', before], user.reload.values_at(:nickname, :encrypted_password)
    patch "/admin/users/#{user.id}", params: { user: { password: 'changed1' } }
    assert_not_equal before, user.reload.encrypted_password

    ["/admin/users/#{user.id}", '/admin/users.csv'].each do |path|
      get path
      assert_not_includes response.body, user.encrypted_password
      assert_not_includes response.body, user.salt
    end
  end

  test '회원을 지우면 탈퇴회원에 남고 함께 쓰는 주소와 다른 회원은 그대로다' do
    user, other, address = build_record(User), build_record(User), build_record(Address)
    UserTargetAddress.create!(user: user, address: address)
    UserReferral.create!(user: user, recommend_user: other)
    delete "/admin/users/#{user.id}"
    assert_equal user.username, DeleteUser.last.username
    assert_equal [false, true, true], [User.exists?(user.id), User.exists?(other.id), Address.exists?(address.id)]
  end

  test '연결된 데이터가 있으면 삭제를 막는다' do
    ad = build_record(Ad)
    delete "/admin/sponsors/#{ad.sponsor_id}"
    assert_match '광고 1', flash[:alert]
    assert Sponsor.exists?(ad.sponsor_id)
  end

  test '검색 창은 처음에 닫혀 있고 조건을 걸면 열린다' do
    get '/admin/sponsors'
    assert_select 'details.admin-search:not([open])'
    get '/admin/sponsors?q=a&start_date=2020-01-01&end_date=2030-01-01'
    assert_select 'details.admin-search[open] .badge', '조건 2개 적용'
  end

  test '사용 여부 스위치' do
    bank = build_record(Bank)
    patch "/admin/banks/#{bank.id}/toggle_enable", params: { enable: false }, as: :json
    assert_response :success
    assert_equal false, bank.reload.flag
  end

  test '스위치가 있는 모든 테이블에서 끄고 켠 값이 저장된다' do
    resources = AdminResource.all.select { |resource| resource.toggle_column && resource.allow?(:update) }
    assert_operator resources.size, :>, 20
    resources.each do |resource|
      record = resource.model == Admin ? create_admin('reader') : build_record(resource.model)
      [false, true].each do |value|
        patch "/admin/#{resource.key}/#{record.id}/toggle_enable", params: { enable: value }, as: :json
        assert_response :success, resource.key
        assert_equal value, resource.model.find(record.id)[resource.toggle_column], resource.key
      end
    end
  end

  test '페이지 링크는 검색 조건을 지키면서 같은 목록으로 이동한다' do
    AdminResource.all.each do |resource|
      next if resource.model == Admin

      record = build_record(resource.model)
      next if resource.model.primary_key != 'id' || resource.model.columns_hash['id'].type != :integer

      attributes = record.attributes.except('id')
      begin
        resource.model.insert_all!(Array.new(20) { attributes })
      rescue ActiveRecord::RecordNotUnique
        next # 같은 값을 여러 번 넣을 수 없는 테이블
      end
      get "/admin/#{resource.key}?start_date=2020-01-01"
      links = css_select('.pagination a[href]').map { |a| a['href'] } - ['#']
      assert_not_empty links, resource.key
      links.each do |link|
        assert_equal "/admin/#{resource.key}", URI(link).path
        assert_equal({ 'page' => '2', 'start_date' => '2020-01-01' }, Rack::Utils.parse_query(URI(link).query))
      end
      (@paged ||= []) << resource.key
    end
    assert_includes @paged, 'targets'
    assert_operator @paged.size, :>, 40
  end

  test '중지한 관리자는 로그인할 수 없고 로그인한 상태도 끊긴다' do
    other = create_admin('reader')
    login = { admin: { email: other.email, password: PASSWORD } }
    delete '/admins/logout'
    post '/admins/login', params: login
    assert_redirected_to '/admin'

    other.update_column(:enable, false)
    get '/admin'
    assert_redirected_to '/admins/login'
    post '/admins/login', params: login
    get '/admin'
    assert_redirected_to '/admins/login'

    other.update_column(:enable, true)
    post '/admins/login', params: login
    get '/admin'
    assert_response :success
  end

  test '중지한 공지·FAQ 는 공개 목록에서 빠진다' do
    [Notice, Faq].each do |model|
      shown = model.create!(title: '보임', flag: true)
      model.create!(title: '숨김', flag: false)
      assert_equal [shown], model.published.to_a
    end
  end

  test '본인 계정은 지우거나 끌 수 없다' do
    delete "/admin/admins/#{@admin.id}"
    patch "/admin/admins/#{@admin.id}/toggle_enable", params: { enable: false }, as: :json
    assert_response :unprocessable_entity
    assert @admin.reload.enable
  end

  test '기록 테이블은 등록할 수 없다' do
    post '/admin/admin_login_logs'
    assert_response :not_found
  end

  test 'CSV 는 엑셀 수식을 글자로 바꾼다' do
    build_record(Sponsor).update!(title: '=1+1')
    get '/admin/sponsors.csv'
    assert_includes response.body, "'=1+1"
  end

  test '로그인하지 않으면 로그인 화면으로 보낸다' do
    delete '/admins/logout'
    %w[/admin /admin/users /admin/users.csv].each do |path|
      get path
      assert_redirected_to '/admins/login'
    end
  end

  test '역할별 권한' do
    bank = build_record(Bank)
    expected = {
      'operator' => { '/admin/banks' => 200, '/admin/admins' => 403, '/admin/role_admins' => 403 },
      'reader' => { '/admin/banks' => 200, '/admin/banks/new' => 403, '/admin/admins' => 403 },
      'sub_operator' => { "/admin/banks/#{bank.id}/edit" => 200, '/admin/banks/new' => 403 },
      'ad_manager' => { '/admin/ads' => 200, '/admin/users' => 403 },
      'store_manager' => { '/admin/store_goods' => 200, '/admin/ads' => 403 },
      'cs_manager' => { '/admin/users' => 200, '/admin/users/new' => 403 },
      'sponsor' => { '/admin/ads' => 403 }
    }
    expected.each do |role, pages|
      sign_in create_admin(role)
      get '/admin'
      assert_response 200, role
      pages.each do |path, status|
        get path
        assert_response status, "#{role} #{path}"
      end
      delete "/admin/banks/#{bank.id}"
      assert_response 403, "#{role} 삭제"
    end
  end

  test '로그인 화면에서 로그인한다' do
    delete '/admins/logout'
    get '/admins/login'
    assert_response :success
    post '/admins/login', params: { admin: { email: @admin.email, password: PASSWORD } }
    follow_redirect!
    assert_response :success
    assert_select '#admin-home'
  end

  private

  def sign_in(admin)
    post '/admins/login', params: { admin: { email: admin.email, password: PASSWORD } }
    assert_redirected_to '/admin'
  end

  def create_admin(role)
    admin = Admin.create!(name: role, email: "#{role}@example.com", password: PASSWORD)
    RoleAdmin.create!(admin: admin, role: Role.create!(title: role, role: role))
    admin
  end

  # 스키마를 보고 필수 값과 참조를 채운 레코드. 화면 확인용이라 모델 검증은 거치지 않는다
  def build_record(model)
    return @admin if model == Admin

    @sequence = @sequence.to_i + 1
    record = model.new
    references = AdminResource.references_of(model)
    model.columns.each do |column|
      name = column.name
      next if name.in?(%w[id created_at updated_at parent_address_id]) || AdminResource.uploads_of(model).include?(name)

      if references[name]
        record[name] = build_record(references[name].klass).id
      elsif record[name].nil?
        record[name] = case column.type
                       when :string, :text then "테스트값#{@sequence}".first(column.limit || 60)
                       when :boolean then true
                       when :date then Date.current
                       when :datetime then Time.current
                       else @sequence
                       end
      end
    end
    record.id = build_record(User).id if model == UserPointCounter
    AdminResource.uploads_of(model).each { |name| record[name] = 'a.png' unless model.columns_hash[name].null }
    if model == User
      record.password = PASSWORD
      record.email = "u#{@sequence}@example.com"
    end
    record.save!(validate: false)
    record
  end
end
