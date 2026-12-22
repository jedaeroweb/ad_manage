require 'test_helper'

class AdsenseTest < ActionDispatch::IntegrationTest
  test '운영 환경에서 광고가 나온다' do
    in_env('production') { get '/faqs' }
    assert_select 'head script[src=?]', 'https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=ca-pub-5400903051441488', 1
    assert_select 'header.site-header ~ #sl_ad[data-controller=adsense] + main#main', 1
    assert_match(/data-ad-client="ca-pub-5400903051441488"\s+data-ad-slot="8412654331"/, response.body)
    assert_select '.ad-placeholder', 0
  end

  test '로그인 화면에는 운영 환경에서도 광고가 나오지 않는다' do
    in_env('production') { get '/login' }
    assert_no_ad
  end

  test '개발 환경에서는 자리만 나온다' do
    in_env('development') { get '/faqs' }
    assert_select 'header.site-header ~ #sl_ad .ad-placeholder', 1
    assert_no_match(/googlesyndication/, response.body)
  end

  test 'ads.txt 에 게시자 ID 가 나온다' do
    get '/ads.txt'
    assert_equal "google.com, pub-5400903051441488, DIRECT, f08c47fec0942fa0\n", response.body
  end

  private

  def assert_no_ad
    assert_response :success
    assert_select '#sl_ad', 0
    assert_no_match(/googlesyndication/, response.body)
  end

  def in_env(name)
    original = Rails.env
    Rails.env = name
    yield
  ensure
    Rails.env = original
  end
end
