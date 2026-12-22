require 'test_helper'

class Admin::StatsControllerTest < ActionDispatch::IntegrationTest
  setup do
    admin = Admin.create!(name: '통계', email: 'stats@example.com', password: 'secret123')
    RoleAdmin.create!(admin: admin, role: Role.find_or_create_by!(role: 'administrator') { |role| role.title = '관리자' })
    post '/admins/login', params: { admin: { email: admin.email, password: 'secret123' } }
    User.delete_all
    # 2026-03-01 은 일요일이라 앞의 두 회원과 다른 주다
    %w[2026-02-26 2026-02-27 2026-03-01 2026-03-01].each_with_index do |date, index|
      User.new(username: "stats#{index}", mobile_num: '010-0000-0000', password: 'secret123',
               service_provider: '', device_id: '', created_at: "#{date} 12:00").save!(validate: false)
    end
  end

  test '회원 통계가 일·주·월 단위로 묶여 나온다' do
    {
      nil => { '2026-03-01' => 2, '2026-02-27' => 1, '2026-02-26' => 1 },
      'day' => { '2026-03-01' => 2, '2026-02-27' => 1, '2026-02-26' => 1 },
      'week' => { '9' => 2, '8' => 2 },
      'month' => { '3' => 2, '2' => 2 }
    }.each do |period, expected|
      get '/admin/stats', params: { type: 'user', period: period }.compact
      assert_response :success, period.to_s
      rows = css_select('table').last.css('tbody tr').map { |row| row.css('td').map { |cell| cell.text.strip } }
      assert_equal expected.to_a, rows.map { |row| [period.in?(%w[week month]) ? row[0][/\d+/] : row[0][/[\d-]+/], row[1].to_i] }, period.to_s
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
end
