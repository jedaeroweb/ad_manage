require 'test_helper'

class FrontTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper
  PASSWORD = 'secret123'

  setup do
    { 1 => ['회원가입', 10], 5 => ['게임실행', -3], 6 => ['게임당첨', 5], 7 => ['현금전환', 50], 8 => ['전화광고보기', 1] }.each do |id, (title, amount)|
      PointType.create!(id: id, title: title, amount: amount)
    end
    AdLogType.create!(id: 2, title: '클릭')
    @user = User.create!(username: 'tester', nickname: '테스터', email: 'tester@example.com', password: PASSWORD, mobile_num: '010-0000-0000',
                         service_provider: 'web', device_id: 'TEST', point: 100)
    @small = RouletteSetting.create!(title: '10포인트', percentage: 30, amount: 10, limit: 0)
    @big = RouletteSetting.create!(title: '1000포인트', percentage: 10, amount: 1000, limit: 1)
    @consolation = RouletteSetting.create!(title: '연속꽝 보상', percentage: 0, amount: 10, limit: 0)
  end

  def login(password = PASSWORD)
    post '/login', params: { user: { username: 'tester', password: password } }
  end

  def balance
    @user.reload.point
  end

  test '로그인하지 않아도 공개 화면이 열리고 회원 전용 화면은 로그인으로 보낸다' do
    %w[/ /login /signup /password_reset/new /ads /roulette /store_goods /attendance /notices /faqs].each do |path|
      get path
      assert_response :success, path
    end
    %w[/points /cash_requests /store_orders /mypage /mypage/edit /mypage/withdraw].each do |path|
      get path
      assert_redirected_to '/login', path
    end
    post '/roulette', as: :json
    assert_response :unauthorized
    assert_equal 0, RoulettePlay.count
  end

  test '아이디와 비밀번호로 로그인하고 기록을 남긴다' do
    login 'wrong-password'
    assert_select '.alert-danger'
    get '/points'
    assert_redirected_to '/login'
    assert_difference('UserLoginLog.count') { login }
    assert_redirected_to '/points' # 보려던 화면으로 돌아간다
    %w[/ /points /cash_requests /store_orders /roulette /attendance /mypage /mypage/edit /mypage/withdraw].each do |path|
      get path
      assert_response :success, path
    end

    @user.update_column(:flag, false)
    get '/points'
    assert_redirected_to '/login'
  end

  test '이메일로도 로그인하고 아이디에는 @ 를 쓸 수 없다' do
    post '/login', params: { user: { username: ' Tester@Example.com ', password: PASSWORD } }
    get '/mypage'
    assert_response :success
    assert_select '.mypage-link'

    delete '/logout'
    post '/login', params: { user: { username: 'tester@example.com', password: 'wrong' } }
    get '/mypage'
    assert_redirected_to '/login'
    assert_not User.new(username: 'tester@example.com', email: 'x@example.com', password: PASSWORD).valid?
  end

  test '마이페이지에서 내 정보만 고친다' do
    login
    patch '/mypage', params: { user: { nickname: '새별명', email: 'new@example.com', mobile_num: '010-0000-0009', point: 9999, username: 'hacker', flag: '0' } }
    assert_redirected_to '/mypage'
    assert_equal ['tester', '새별명', 'new@example.com', '010-0000-0009', 100, true],
                 @user.reload.values_at(:username, :nickname, :email, :mobile_num, :point, :flag)

    patch '/mypage', params: { user: { nickname: '', email: 'new@example.com', mobile_num: '' } }
    assert_response :unprocessable_entity
    assert_equal '새별명', @user.reload.nickname
  end

  test '비밀번호는 현재 비밀번호가 맞아야 바꾸고 로그인은 유지된다' do
    login
    change = ->(current, password, confirmation = password) do
      patch '/mypage/password', params: { user: { current_password: current, password: password, password_confirmation: confirmation } }
    end
    [['wrong', 'changed123'], [PASSWORD, ''], [PASSWORD, 'changed123', 'different']].each do |values|
      change.call(*values)
      assert_response :unprocessable_entity
      assert @user.reload.valid_password?(PASSWORD)
    end

    change.call(PASSWORD, 'changed123')
    assert_redirected_to '/mypage'
    follow_redirect!
    assert_response :success
    assert @user.reload.valid_password?('changed123')
  end

  def reset_token
    perform_enqueued_jobs { post '/password_reset', params: { email: ' Tester@example.com ' } }
    mail = ActionMailer::Base.deliveries.last
    assert_equal ['tester@example.com'], mail.to
    CGI.unescape(mail.text_part.decoded[/token=(\S+)/, 1])
  end

  def reset_password(token, password, confirmation = password)
    patch '/password_reset', params: { token: token, user: { password: password, password_confirmation: confirmation } }
  end

  test '메일의 링크로 비밀번호를 한 번만 다시 정한다' do
    token = reset_token
    get '/password_reset/edit', params: { token: token }
    assert_response :success

    [['', ''], ['abc', 'abc'], ['changed123', 'different']].each do |password, confirmation|
      reset_password(token, password, confirmation)
      assert_response :unprocessable_entity
    end
    patch '/password_reset', params: { token: token, user: { password: 'changed123' } }
    assert_response :unprocessable_entity
    assert @user.reload.valid_password?(PASSWORD)

    reset_password(token, 'changed123')
    assert_redirected_to '/login'
    assert @user.reload.valid_password?('changed123')

    reset_password(token, 'again12345')
    assert_redirected_to '/password_reset/new'
    assert @user.reload.valid_password?('changed123')
  end

  test '재설정 링크는 30분 뒤나 이용 중지 뒤에는 쓸 수 없다' do
    token = reset_token
    travel(31.minutes) { reset_password(token, 'changed123') }
    assert_redirected_to '/password_reset/new'
    @user.update_column(:flag, false)
    [token, 'wrong', ''].each do |value|
      reset_password(value, 'changed123')
      assert_redirected_to '/password_reset/new'
    end
    assert @user.reload.valid_password?(PASSWORD)
  end

  test '없는 이메일과 중지된 회원에게는 메일을 보내지 않고 안내는 똑같다' do
    post '/password_reset', params: { email: 'tester@example.com' }
    message = flash[:notice]
    @user.update_column(:flag, false)
    ['none@example.com', '', 'tester@example.com'].each do |email|
      assert_no_enqueued_emails { post '/password_reset', params: { email: email } }
      assert_redirected_to '/login'
      assert_equal message, flash[:notice]
    end
  end

  test '비밀번호를 확인하고 탈퇴하면 탈퇴회원에 남고 로그아웃된다' do
    login
    delete '/mypage/withdraw', params: { current_password: 'wrong' }
    assert_response :unprocessable_entity
    assert User.exists?(@user.id)

    delete '/mypage/withdraw', params: { current_password: PASSWORD }
    assert_redirected_to '/'
    assert_not User.exists?(@user.id)
    assert_equal ['tester', 'tester@example.com'], DeleteUser.last.values_at(:username, :email)
    get '/mypage'
    assert_redirected_to '/login'
  end

  test '처리 중인 현금전환이 있으면 탈퇴할 수 없다' do
    [[1, '신청완료'], [2, '처리완료']].each { |id, title| RequestType.create!(id: id, title: title) }
    cash = Request.new(user_id: @user.id, request_type_id: 1, amount: 10, account_number: '1', bank_id: 1, request_setting_id: 1)
    cash.save!(validate: false)
    login
    delete '/mypage/withdraw', params: { current_password: PASSWORD }
    assert_redirected_to '/mypage/withdraw'
    assert User.exists?(@user.id)
    assert_equal 0, DeleteUser.count

    cash.update_column(:request_type_id, 2)
    delete '/mypage/withdraw', params: { current_password: PASSWORD }
    assert_not User.exists?(@user.id)
  end

  test '모바일 메뉴에 로그인 여부에 맞는 항목이 나온다' do
    get '/faqs'
    assert_select '.brand', '제대로광고'
    assert_select '#mobile-menu nav li a', 7
    assert_select '#mobile-menu nav li a.active', '자주 묻는 질문'
    login
    get '/store_orders'
    assert_select '#mobile-menu nav li a', 10
    assert_select '#mobile-menu nav li a.active', '주문 내역'
    assert_select '#mobile-settings [data-action="theme#toggle"]'
    assert_select '#mobile-settings li a[hreflang]', 4
    assert_select '#mobile-settings address'
    assert_select '#mobile-menu form[action="/logout"]'
  end

  test '메인에는 로그인한 회원의 포인트 상자가 없다' do
    login
    get '/'
    assert_select '.balance', 0
    assert_select '.balance-chip', 1
  end

  test '탈퇴 후 같은 이메일이나 휴대폰 번호로 재가입하면 가입 포인트를 주지 않는다' do
    login
    delete '/mypage/withdraw', params: { current_password: PASSWORD }
    [['tester', 'other@example.com', '010 00000000', 0], ['second', 'Tester@Example.com', '010-0000-0005', 0],
     ['third1', 'third@example.com', '010-0000-0006', 10]].each do |username, email, mobile, point|
      post '/signup', params: { user: { username: username, nickname: username, email: email, mobile_num: mobile, password: PASSWORD, password_confirmation: PASSWORD } }
      assert_redirected_to '/'
      user = User.find_by!(username: username)
      assert_equal [point, point.zero? ? 0 : 1], [user.point, Point.where(user_id: user.id).count], username
      assert_equal point.zero?, flash[:notice].include?('재가입'), username
      delete '/logout'
    end
  end

  test '회원가입하면 바로 로그인되고 가입 포인트를 받는다' do
    values = { username: 'newuser', nickname: '새회원', email: 'new@example.com', mobile_num: '010-0000-0001', password: PASSWORD, password_confirmation: PASSWORD }
    post '/signup', params: { user: values.merge(point: 99_999) }
    assert_redirected_to '/'
    assert_equal 10, User.find_by!(username: 'newuser').point

    delete '/logout'
    post '/signup', params: { user: values.merge(username: 'another', email: 'a@example.com') }
    assert_select '.alert-danger', /별명/
    assert_not User.exists?(username: 'another')
  end

  test '룰렛은 확률 구간대로 고르고 남은 확률은 꽝이다' do
    settings = [@small, @big]
    assert_equal @small, RoulettePlay.pick(0, settings)
    assert_equal @small, RoulettePlay.pick(29.99, settings)
    assert_equal @big, RoulettePlay.pick(30, settings)
    assert_nil RoulettePlay.pick(40, settings)
    assert_equal [@small, @big, nil], RoulettePlay.slots
  end

  test '룰렛 화면에 확률을 보여 주지 않는다' do
    get '/roulette'
    assert_no_match(/확률|percentage|\d%/, css_select('main').to_s)
    login
    get '/roulette'
    assert_no_match(/확률|percentage|\d%/, css_select('main').to_s)
    post '/roulette', as: :json
    assert_no_match(/percentage/, response.body)
  end

  test '룰렛을 돌리면 비용을 빼고 당첨금을 준다' do
    RoulettePlay.play!(@user, 0, 0)
    assert_equal 107, balance
    assert_equal [-3, 10], Point.where(user_id: @user.id).order(:id).pluck(:amount)

    play = RoulettePlay.play!(@user, 0, 99)
    assert_nil play.roulette_setting
    assert_equal 104, balance
  end

  test '하루 제한을 넘긴 당첨은 꽝이 된다' do
    assert_equal @big, RoulettePlay.play!(@user, 0, 35).roulette_setting
    assert_nil RoulettePlay.play!(@user, 0, 35).roulette_setting
  end

  test '다섯 번 연속 꽝이면 보상을 주고 다시 센다' do
    results = 6.times.map { RoulettePlay.play!(@user, 0, 99).roulette_setting }
    assert_equal [nil, nil, nil, nil, @consolation, nil], results
    assert_equal 100 - 18 + 10, balance
  end

  test '포인트가 모자라면 룰렛을 돌릴 수 없고 아무것도 남지 않는다' do
    @user.update_column(:point, 2)
    login
    assert_no_difference(['RoulettePlay.count', 'Point.count']) { post '/roulette', as: :json }
    assert_response :unprocessable_entity
    assert_equal 2, balance
  end

  test '룰렛 응답의 칸 번호와 잔액이 기록과 맞는다' do
    login
    10.times do
      post '/roulette', as: :json
      assert_response :success
      data = response.parsed_body
      setting = RoulettePlay.order(:id).last.roulette_setting
      slot = RoulettePlay.slots[data['index']]
      setting.nil? || setting == @consolation ? assert_nil(slot) : assert_equal(setting, slot)
      assert_equal balance, data['balance']
    end
  end

  test '줄 선물이 있을 때만 상품 칸이 나오고 당첨되면 선물을 기록한다' do
    prize = RouletteSetting.create!(title: '상품', percentage: 5, amount: 0, limit: 0)
    assert_not_includes RoulettePlay.slots, prize
    RoulettePresent.insert!({ title: '커피', photo: 'a.png', flag: true, created_at: Time.current, updated_at: Time.current })
    assert_includes RoulettePlay.slots, prize
    assert_equal ['커피'], RoulettePlay.play!(@user, 0, 42).roulette_present.map(&:title)
  end

  test '광고 포인트는 한 번만 받는다' do
    admin = Admin.create!(name: 'a', email: 'a@example.com', password: PASSWORD)
    ad = Ad.create!(title: '광고', flag: true, ad_type: AdType.create!(title: '배너'), sponsor: Sponsor.create!(title: 's'), admin: admin, agent: admin,
                    ad_state_attributes: { view_reward: 5, view_target: 10 })
    login
    get "/ads/#{ad.id}"
    assert_response :not_found # 일정이 없는 광고

    AdSchedule.create!(ad: ad, start_time: 1.day.ago, end_time: 1.day.from_now, expire_time: 2.days.from_now, **(0..6).to_h { |day| [:"weekday#{day}", true] })
    get "/ads/#{ad.id}"
    assert_response :success
    2.times { post "/ads/#{ad.id}/reward" }
    assert_equal 105, balance
    assert_equal 1, ad.ad_state.reload.view_total
  end

  test '상품을 사면 포인트와 재고가 줄고 모자라면 되돌린다' do
    StoreOrderStatus.create!(id: 1, title: '주문접수')
    good = StoreGood.create!(title: '커피', store_type: StoreType.create!(title: '포인트'), description_short: 'a', description: 'b', sale_price: 60, sale_type: 'point',
                             stock_count: 5, flag: true, sale_start_time: 1.day.ago, sale_end_time: 1.day.from_now)
    login
    get "/store_goods/#{good.id}"
    assert_response :success
    address = { customer_tel: '1', delivery_tel: '2', delivery_zipcode: '3', delivery_address_1: '주소' }
    post '/store_orders', params: { store_good_id: good.id, store_order: address.merge(delivery_address_1: '') }
    assert_response :unprocessable_entity
    assert_equal [100, 5], [balance, good.reload.stock_count]

    2.times { post '/store_orders', params: { store_good_id: good.id, store_order: address.merge(amount: 1) } }
    assert_equal [40, 4, 1], [balance, good.reload.stock_count, StoreOrder.count]
  end

  test '현금전환을 신청하면 포인트가 줄고 모자라면 신청되지 않는다' do
    RequestType.create!(id: 1, title: '신청완료')
    setting = RequestSetting.create!(title: '60', amount: 60)
    values = { request_setting_id: setting.id, bank_id: Bank.create!(title: '기타은행').id, account_number: '1-2-3' }
    login
    post '/cash_requests', params: { request: values.merge(account_number: '') }
    assert_response :unprocessable_entity
    2.times { post '/cash_requests', params: { request: values.merge(amount: 1) } }
    assert_equal [40, 1, 60, -60], [balance, Request.count, Request.last.amount, Request.last.point.amount]
  end

  test '출석은 하루 한 번이고 이어진 날을 센다' do
    event = AttendanceEvent.create!(title: '출석', flag: true)
    Attendance.create!(attendance_event: event, user: @user, today: Date.yesterday, count: 3, flag: true)
    login
    2.times { post '/attendance' }
    assert_equal [3, 4], Attendance.order(:today).pluck(:count)
  end

  test '공개 게시판은 보기만 되고 중지한 글은 나오지 않는다' do
    shown = Notice.create!(title: '보임', notice_content_attributes: { content: '내용' })
    hidden = Notice.create!(title: '숨김', flag: false)
    get '/notices'
    assert_match '보임', response.body
    assert_no_match '숨김', response.body
    get "/notices/#{shown.id}"
    assert_response :success
    get "/notices/#{hidden.id}"
    assert_response :not_found
    delete "/notices/#{shown.id}"
    assert_response :not_found
    assert Notice.exists?(shown.id)
  end
end
