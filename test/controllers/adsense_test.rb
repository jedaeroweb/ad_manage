require 'test_helper'

class AdsenseTest < ActionDispatch::IntegrationTest
  KEYS = %w[ADSENSE_CLIENT ADSENSE_SLOT].freeze

  setup do
    @env = ENV.to_h.slice(*KEYS)
    KEYS.each { |key| ENV.delete(key) }
  end

  teardown { KEYS.each { |key| ENV[key] = @env[key] } }

  test '운영 환경에서 .env 값이 모두 있으면 광고가 나온다' do
    ENV.update('ADSENSE_CLIENT' => 'ca-pub-123', 'ADSENSE_SLOT' => '456')
    in_env('production') { get '/faqs' }
    assert_select 'head script[src=?]', 'https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=ca-pub-123', 1
    assert_select 'header.site-header ~ #sl_ad[data-controller=adsense] + main#main', 1
    assert_match(/data-ad-client="ca-pub-123"\s+data-ad-slot="456"/, response.body)
    assert_select '.ad-placeholder', 0
    in_env('production') { get '/login' }
    assert_no_ad
  end

  test '값이 하나라도 없거나 틀리면 운영 환경에 아무것도 나오지 않는다' do
    [[nil, nil], ['ca-pub-123', ''], ['', '456'], ['"><script>', '456']].each do |client, slot|
      ENV.update('ADSENSE_CLIENT' => client, 'ADSENSE_SLOT' => slot)
      in_env('production') { get '/faqs' }
      assert_no_ad
    end
  end

  test '개발 환경에서는 값과 상관없이 자리만 나온다' do
    [nil, 'ca-pub-123'].each do |client|
      ENV.update('ADSENSE_CLIENT' => client, 'ADSENSE_SLOT' => '456')
      in_env('development') { get '/faqs' }
      assert_select 'header.site-header ~ #sl_ad .ad-placeholder', 1
      assert_no_match(/googlesyndication/, response.body)
    end
  end

  test 'ads.txt 는 게시자 ID 가 있을 때만 나온다' do
    get '/ads.txt'
    assert_response :not_found
    ENV['ADSENSE_CLIENT'] = 'ca-pub-123'
    get '/ads.txt'
    assert_equal "google.com, pub-123, DIRECT, f08c47fec0942fa0\n", response.body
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
