require 'test_helper'

class DemoLoginTest < ActionDispatch::IntegrationTest
  KEYS = %w[DEMO DEMO_USER_LOGIN DEMO_USER_PASSWORD DEMO_ADMIN_LOGIN DEMO_ADMIN_PASSWORD].freeze

  setup do
    @env = ENV.to_h.slice(*KEYS)
    KEYS.each { |key| ENV.delete(key) }
  end

  teardown do
    KEYS.each { |key| ENV[key] = @env[key] }
  end

  test 'DEMO=true 이면 로그인 폼이 채워져 있다' do
    ENV['DEMO'] = 'true'
    assert_forms ['user1', '123456'], ['admin@jedaeroweb.co.kr', 'a12345']
  end

  test '데모 계정을 환경변수로 바꿀 수 있다' do
    ENV.update('DEMO' => 'true', 'DEMO_USER_LOGIN' => 'guest', 'DEMO_USER_PASSWORD' => 'guest-pw',
               'DEMO_ADMIN_LOGIN' => 'demo@example.com', 'DEMO_ADMIN_PASSWORD' => 'admin-pw')
    assert_forms ['guest', 'guest-pw'], ['demo@example.com', 'admin-pw']
  end

  test 'DEMO 가 없거나 false 이면 비어 있다' do
    [nil, '', 'false'].each do |value|
      ENV['DEMO'] = value
      assert_forms [nil, nil], [nil, nil]
    end
  end

  private

  def assert_forms(user, admin)
    get '/login'
    assert_equal user, values('user[username]', 'user[password]')
    get '/admins/login'
    assert_equal admin, values('admin[email]', 'admin[password]')
  end

  def values(*names)
    names.map { |name| css_select("input[name='#{name}']").first['value'] }
  end
end
