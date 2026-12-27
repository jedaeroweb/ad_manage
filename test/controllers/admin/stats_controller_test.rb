require 'test_helper'

class Admin::StatsControllerTest < ActionDispatch::IntegrationTest
  setup do
    admin = Admin.create!(name: '통계', email: 'stats@example.com', password: 'secret123')
    RoleAdmin.create!(admin: admin, role: Role.find_or_create_by!(role: 'administrator') { |role| role.title = '관리자' })
    post '/admins/login', params: { admin: { email: admin.email, password: 'secret123' } }
    User.delete_all
    # 2026-03-01 은 일요일이라 앞의 두 회원과 다른 주다. 한국 시간 08:00 은 UTC 로 전날이다
    %w[2026-02-26 2026-02-27 2026-03-01 2026-03-01].each_with_index do |date, index|
      User.new(username: "stats#{index}", mobile_num: '010-0000-0000', password: 'secret123',
               service_provider: '', device_id: '', created_at: Time.zone.parse("#{date} 08:00")).save!(validate: false)
    end
  end

  test '회원 통계가 일·주·월 단위로 묶여 나온다' do
    {
      nil => { '2026-03-01' => 2, '2026-02-27' => 1, '2026-02-26' => 1 },
      'day' => { '2026-03-01' => 2, '2026-02-27' => 1, '2026-02-26' => 1 },
      'week' => { '2026-03-01' => 2, '2026-02-22' => 2 },
      'month' => { '2026-03' => 2, '2026-02' => 2 }
    }.each do |period, expected|
      get '/admin/stats', params: { type: 'user', period: period }.compact
      assert_response :success, period.to_s
      rows = css_select('table').last.css('tbody tr').map { |row| row.css('td').map { |cell| cell.text.strip } }
      assert_equal expected.to_a, rows.map { |row| [row[0][/[\d-]+/], row[1].to_i] }, period.to_s
      assert_equal [0], rows.map { |row| row[2].to_i }.uniq
    end
  end

  test '회원 통계는 회원 구분을 고르거나 결과가 없어도 열린다' do
    %w[1 2].each do |member_type|
      get '/admin/stats', params: { type: 'user', member_type: member_type }
      assert_response :success
    end
    User.delete_all
    get '/admin/stats', params: { type: 'user' }
    assert_response :success
  end

  test '회원 통계가 여러 페이지로 나뉜다' do
    get '/admin/stats', params: { type: 'user', per_page: 1, page: 2 }
    assert_response :success
    assert_match '2026-02-27', css_select('table').last.text
  end

  test '모든 통계 화면이 기간마다 열린다' do
    [nil, 'user', 'market', 'banner', 'app', 'receive', 'receive_and_call'].product([nil, 'day', 'week', 'month']).each do |type, period|
      get '/admin/stats', params: { type: type, period: period }.compact
      assert_response :success, "#{type} #{period}"
    end
  end

  test '광고 통계는 제목과 상관없이 광고별·기록별 로그 수를 더한다' do
    { 'banner' => 1, 'receive' => 2 }.each do |type, ad_type_id|
      ads = ["It's 50% \"세일\"", '같은 제목', '같은 제목'].map { |title| create_ad(title, ad_type_id) }
      create_stats(ads[0], 8, '2026-02-27' => 3, '2026-03-01' => 4)
      create_stats(ads[1], 8, '2026-03-01' => 5)
      create_stats(ads[2], 8, '2026-03-02' => 6)

      { 'day' => [[0, 0, 6], [4, 5, 0], [3, 0, 0]], 'week' => [[4, 5, 6], [3, 0, 0]], 'month' => [[4, 5, 6], [3, 0, 0]] }.each do |period, expected|
        get '/admin/stats', params: { type: type, ad_type_id: ad_type_id, period: period }
        assert_response :success, "#{type} #{period}"
        assert_equal expected.map(&:sort).sort, counts.map(&:sort).sort, "#{type} #{period}"
      end
      get '/admin/stats', params: { type: type, ad_type_id: ad_type_id, ad_id: [ads[0].id], ad_log_type_id: 8 }
      assert_response :success
    end
  end

  test '수신·발신 통계는 기록 유형별 로그 수를 더한다' do
    [[3, '수신'], [4, '발신']].each { |id, title| AdLogType.find_or_create_by!(id: id) { |type| type.title = title } }
    ad = create_ad('전화', 2)
    create_stats(ad, 3, '2026-02-27' => 7, '2026-03-01' => 2)
    create_stats(ad, 4, '2026-03-01' => 9)

    %w[day week month].each do |period|
      get '/admin/stats', params: { type: 'receive_and_call', ad_type_id: 2, period: period }
      assert_response :success, period
      assert_equal [[9, 2], [0, 7]], counts, period
    end
  end

  test '회원 통계는 연도가 다르면 나누고 번호가 없으면 미인증으로 센다' do
    User.first.update_columns(created_at: Time.zone.parse('2025-02-10'), mobile_num: '')
    get '/admin/stats', params: { type: 'user', period: 'month' }
    assert_equal [[2, 0], [1, 0], [0, 1]], counts
  end

  test '검색한 날짜만 나오고 입력한 날짜가 남는다' do
    { '2026-02-27' => '2026-02-28', '02/27/2026' => '02/28/2026' }.each do |from, to|
      get '/admin/stats', params: { type: 'user', start_date: from, end_date: to }
      assert_equal [[1, 0]], counts
      assert_select 'input[name=start_date][value=?]', '2026-02-27'
    end
    get '/admin/stats', params: { type: 'user', start_date: '2026-13-99', end_date: 'x' }
    assert_response :success
    assert_equal 3, counts.size
  end

  test '모든 통계를 엑셀로 내려받을 수 있다' do
    create_stats(create_ad('A & <B>', 1), 8, '2026-03-01' => 4)
    %w[user market banner app receive receive_and_call].each do |type|
      get '/admin/stats.xls', params: { type: type }
      assert_response :success, type
      assert_equal 'application/vnd.ms-excel', response.media_type
      assert_match(/attachment.*\.xls/, response.headers['Content-Disposition'])
      rows = Nokogiri::XML(response.body, &:strict).remove_namespaces!.css('Row')
      assert_equal 4, rows.size if type == 'user'
      assert_equal ['A & <B>', '4'], rows.map { |row| row.css('Data').last.text } if type == 'banner'
    end
  end

  test '광고 유형을 주소에 넣지 않아도 화면에 맞는 광고가 나온다' do
    AdType.create!(title: '배너', file_prefix: 'ad_banner', max_file_count: 1)
    type = AdType.create!(title: 'App', file_prefix: 'ad_list', max_file_count: 1)
    ad = create_ad('앱 광고', type.id)
    create_stats(ad, 8, '2026-03-01' => 6)
    get '/admin/stats', params: { type: 'app', ad_type_id: '' }
    assert_equal [[6]], counts
    assert_select "th a[href='/admin/stats/#{ad.id}']", '앱 광고'
  end

  test '광고 상세 통계가 기록 유형별로 나온다' do
    [[1, '노출'], [2, '클릭']].each { |id, title| AdLogType.find_or_create_by!(id: id) { |type| type.title = title } }
    ad = create_ad('상세', 1)
    create_stats(ad, 1, '2026-02-27' => 5, '2026-03-01' => 3)
    create_stats(ad, 2, '2026-03-01' => 1)
    [nil, 'day', 'week', 'month'].each do |period|
      get "/admin/stats/#{ad.id}", params: { period: period }.compact
      assert_response :success
      assert_equal [[3, 1, 0], [5, 0, 0]], counts, period.to_s
    end
    get "/admin/ads/#{ad.id}"
    assert_select "a[href='/admin/stats/#{ad.id}']"
  end

  test '통계 메뉴는 볼 권한이 있는 관리자에게만 나오고 권한이 없으면 막힌다' do
    get '/admin'
    assert_select 'aside a[href=?]', '/admin/stats?type=user'
    ad = create_ad('권한', 1)
    RoleAdmin.last.role.update!(role: 'store_manager')
    get '/admin'
    assert_select 'aside a[href=?]', '/admin/stats?type=user', 0
    ['/admin/stats', "/admin/stats/#{ad.id}"].each do |path|
      get path
      assert_response :forbidden
    end
  end

  test '통계 화면에 빠진 문구가 없다' do
    %w[user market banner app receive receive_and_call].each do |type|
      get '/admin/stats', params: { type: type }
      assert_no_match(/translation[ _]missing/i, response.body, type)
    end
  end

  test '검색 창은 닫혀 있다가 조건을 걸어 찾으면 열린다' do
    %w[user market banner app receive receive_and_call].each do |type|
      get '/admin/stats', params: { type: type, period: 'day' }
      assert_select 'details.admin-search', 1, type
      assert_select 'details.admin-search[open]', 0, type
    end
    get '/admin/stats', params: { type: 'user', member_type: '1', start_date: '2026-02-01', end_date: '2026-03-31' }
    assert_select 'details.admin-search[open] .badge', '조건 2개 적용'
    assert_select "details a[href='/admin/stats?type=user']"
    ad = create_ad('검색', 1)
    get "/admin/stats/#{ad.id}"
    assert_select 'details.admin-search:not([open])', 1
    get '/admin/stats', params: { type: 'banner', ad_id: ad.id }
    assert_select 'details.admin-search[open] select[name=ad_id] option[selected]', '검색'
  end

  private

  def counts
    css_select('table').last.css('tbody tr').map { |row| row.css('td').drop(1).map { |cell| cell.text.to_i } }
  end

  def create_ad(title, ad_type_id)
    Ad.new(title: title, ad_type_id: ad_type_id, sponsor_id: 1, agent_id: 1, admin_id: 1, description: '').tap { |ad| ad.save!(validate: false) }
  end

  def create_stats(ad, ad_log_type_id, counts)
    counts.each { |date, count| AdDailyStat.create!(ad: ad, ad_log_type_id: ad_log_type_id, date: date, hour: 0, log_count: count, point_sum: 0) }
  end
end
