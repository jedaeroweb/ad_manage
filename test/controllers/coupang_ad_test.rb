require 'test_helper'

class CoupangAdTest < ActionDispatch::IntegrationTest
  test '운영 환경에서 광고가 나온다' do
    in_env('production') { get '/faqs' }
    assert_select 'header.site-header ~ #sl_ad + main#main', 1
    options = JSON.parse(css_select('#sl_ad [data-controller=coupang-ad]').first['data-coupang-ad-options-value'])
    assert_equal [1070751, 'AF6308864', '1296', '140'], options.values_at('id', 'trackingCode', 'width', 'height')
    assert_no_match(/googlesyndication/, response.body)
    assert_select '.ad-placeholder', 0
  end

  test '로그인 화면에는 운영 환경에서도 광고가 나오지 않는다' do
    in_env('production') { get '/login' }
    assert_no_ad
  end

  test '개발 환경에서는 자리만 나온다' do
    in_env('development') { get '/faqs' }
    assert_select 'header.site-header ~ #sl_ad .ad-placeholder', 1
    assert_select '[data-controller=coupang-ad]', 0
  end

  test 'ads.txt 에 게시자 ID 가 나온다' do
    get '/ads.txt'
    assert_equal "google.com, pub-5400903051441488, DIRECT, f08c47fec0942fa0\n", response.body
  end

  private

  def assert_no_ad
    assert_response :success
    assert_select '#sl_ad', 0
  end

  def in_env(name)
    original = Rails.env
    Rails.env = name
    yield
  ensure
    Rails.env = original
  end
end
