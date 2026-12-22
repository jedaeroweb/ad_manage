require 'test_helper'

class LocaleTest < ActionDispatch::IntegrationTest
  PASSWORD = 'secret123'
  PUBLIC_PATHS = %w[/ /login /signup /password_reset/new /ads /roulette /store_goods /attendance /notices /faqs].freeze
  MEMBER_PATHS = %w[/ /points /cash_requests /store_orders /roulette /attendance /mypage /mypage/edit /mypage/withdraw].freeze

  setup do
    # 회원 화면에 나오는 DB 이름은 translations 테이블의 번역으로 바뀐다 (db/seeds.rb 와 같은 방식)
    PointType.create!(id: 1, title: '회원가입', amount: 10).translate(:title, en: 'Sign-up', ja: '会員登録', 'zh-CN': '注册')
    PointType.create!(id: 5, title: '게임실행', amount: -3).translate(:title, en: 'Roulette play', ja: 'ルーレット利用', 'zh-CN': '转盘游戏')
    RouletteSetting.create!(title: '10포인트', percentage: 30, amount: 10, limit: 0).translate(:title, en: '10 pts', ja: '10ポイント', 'zh-CN': '10积分')
    @user = User.create!(username: 'tester', nickname: 'Tester', email: 'tester@example.com', password: PASSWORD, mobile_num: '010-0000-0000',
                         service_provider: 'web', device_id: 'TEST', point: 100)
    Point.create!(user_id: @user.id, point_type_id: 1, amount: 10)
  end

  def flat_keys(hash, prefix = nil)
    hash.flat_map { |key, value| value.is_a?(Hash) ? flat_keys(value, [prefix, key].compact.join('.')) : [[prefix, key].compact.join('.')] }
  end

  # 언어 이름(한국어)만 빼고 화면에 한글이 남아 있으면 안 된다
  def assert_no_korean(path, status = :success)
    assert_response status, path
    assert_no_match(/translation missing|translation_missing/i, response.body, path)
    assert_empty response.body.gsub('한국어', '').scan(/[^<>"]*[가-힣][^<>"]*/), path
  end

  test '네 언어 파일의 키가 같다' do
    files = %w[ko en ja zh-CN].index_with { |code| flat_keys(YAML.load_file(Rails.root.join("config/locales/#{code}_user.yml"))[code]).reject { |key| key.start_with?('front.db.') } }
    %w[ja zh-CN].each { |code| assert_equal files['en'].sort, files[code].sort - ['service_name'], code }
    assert_empty files['ko'] - files['en']
    (files['en'] - files['ko']).each { |key| assert I18n.exists?(key, :ko), key }
  end

  test '영어, 일본어, 중국어 화면에 한국어가 남지 않는다' do
    { 'en' => 'Jedaero Ads', 'ja' => 'Jedaero Ads', 'zh-CN' => '正确广告' }.each do |code, name|
      get '/', params: { locale: code }
      assert_select 'html[lang=?]', code
      assert_select '.brand', name
      PUBLIC_PATHS.each { |path| get path; assert_no_korean(path) }
      post '/login', params: { user: { username: 'tester', password: 'wrong' } }
      assert_no_korean('로그인 실패', :unprocessable_entity)
      post '/signup', params: { user: { username: 'a@', nickname: 'Tester', email: 'x', password: '1' } }
      assert_no_korean('가입 실패', :unprocessable_entity)
      get '/mypage'
      follow_redirect!
      assert_no_korean('로그인 요구')
      post '/login', params: { user: { username: 'tester', password: PASSWORD } }
      MEMBER_PATHS.each { |path| get path; assert_no_korean(path) }
      patch '/mypage/password', params: { user: { current_password: 'x', password: '1', password_confirmation: '2' } }
      assert_response :unprocessable_entity
      assert_empty response.body.gsub('한국어', '').scan(/[가-힣]+/)
      delete '/logout'
    end
  end

  test '언어를 기억하고 잘못된 언어는 무시한다' do
    get '/faqs', params: { locale: 'en' }
    get '/notices'
    assert_select 'html[lang=en]'
    %w[xx fr].each do |code|
      get '/notices', params: { locale: code }
      assert_response :success
      assert_select 'html[lang=en]'
    end
    get '/notices', params: { locale: { a: 1 } }
    assert_response :success
    get '/admins/login'
    assert_select 'html[lang=ko]'
    get '/notices', params: { locale: 'ko' }
    assert_select 'html[lang=ko]'
  end

  test '언어를 바꿔도 보던 화면과 조건이 유지된다' do
    get '/notices', params: { page: 2 }
    assert_select '.lang-menu a', 4
    assert_select '.lang-menu a[href=?]', '/notices?locale=en&page=2'
    post '/login', params: { user: { username: 'tester', password: PASSWORD } }
    patch '/mypage/password', params: { user: { current_password: 'x', password: '1' } }, headers: { 'Referer' => 'http://www.example.com/mypage/edit?locale=ko' }
    assert_select '.lang-menu a[href=?]', '/mypage/edit?locale=en'
  end

  test '재설정 메일도 고른 언어로 간다' do
    extend ActionMailer::TestHelper
    get '/', params: { locale: 'en' }
    perform_enqueued_jobs { post '/password_reset', params: { email: 'tester@example.com' } }
    mail = ActionMailer::Base.deliveries.last
    assert_equal '[Jedaero Ads] Reset your password', mail.subject
    assert_no_match(/[가-힣]/, mail.text_part.decoded.force_encoding('UTF-8') + mail.html_part.decoded.force_encoding('UTF-8'))
  end

  test 'DB 내용은 고른 언어의 번역으로 나오고, 번역이 없으면 한국어로 나온다' do
    notice = Notice.create!(title: '점검 안내', notice_content_attributes: { content: '내일 점검합니다' })
    notice.translate(:title, en: 'Maintenance notice', ja: 'メンテナンスのお知らせ')
    notice.notice_content.translate(:content, en: 'Maintenance tomorrow')

    get "/notices/#{notice.id}", params: { locale: 'en' }
    assert_match 'Maintenance notice', response.body
    assert_match 'Maintenance tomorrow', response.body
    get "/notices/#{notice.id}", params: { locale: 'ja' }
    assert_match 'メンテナンスのお知らせ', response.body
    assert_match '내일 점검합니다', response.body
    get "/notices/#{notice.id}", params: { locale: 'ko' }
    assert_match '점검 안내', response.body

    # 모델이 읽는 값도 언어를 따른다. 관리자 화면은 항상 한국어라 원래 값이 보인다
    I18n.with_locale(:en) { assert_equal 'Maintenance notice', notice.reload.title }
    assert_equal '점검 안내', I18n.with_locale(:ko) { notice.reload.title }

    # 번역은 레코드와 함께 지워진다
    assert_difference('Translation.count', -3) { notice.destroy } # 제목 2개 + 본문 1개
  end
end
