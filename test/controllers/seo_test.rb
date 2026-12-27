require 'test_helper'

class SeoTest < ActionDispatch::IntegrationTest
  PUBLIC_PATHS = %w[/ /ads /roulette /store_goods /attendance /notices /faqs].freeze

  setup do
    @app_host = ENV.delete('APP_HOST')
    PointType.create!(id: 5, title: '게임실행', amount: -3)
    @notice = Notice.create!(title: 'A & B <공지>', notice_content_attributes: { content: "첫 줄 \"내용\" & 끝\n둘째 줄" })
    @notice.translate(:title, en: 'News')
    @hidden = Notice.create!(title: '숨김', flag: false, notice_content_attributes: { content: 'x' })
  end

  teardown { ENV['APP_HOST'] = @app_host }

  test '공개 화면마다 제목·설명·대표 주소·언어별 주소가 있다' do
    pages = PUBLIC_PATHS.map do |path|
      get path
      assert_response :success, path
      assert_select 'link[rel=canonical][href=?]', "http://www.example.com#{path}", 1
      assert_select 'link[rel=alternate][hreflang]', 5
      assert_select 'link[hreflang=en][href=?]', "http://www.example.com#{path}?locale=en"
      assert_select 'meta[name=robots]', 0
      assert_select 'meta[property="og:image"][content=?]', 'http://www.example.com/og-image.png'
      [css_select('title').text, css_select('meta[name=description]').first['content']]
    end
    assert_equal PUBLIC_PATHS.size, pages.map(&:first).uniq.size
    assert_equal PUBLIC_PATHS.size, pages.map(&:last).uniq.size
  end

  test '대표 주소는 언어와 쪽 번호만 남기고 APP_HOST 를 쓴다' do
    ENV['APP_HOST'] = 'ad.example.com'
    get '/notices', params: { locale: 'en', page: 2, utm_source: 'x' }
    assert_select 'link[rel=canonical][href=?]', 'https://ad.example.com/notices?locale=en&page=2'
    assert_select 'link[hreflang=ko][href=?]', 'https://ad.example.com/notices?page=2'
    assert_select 'meta[property="og:locale"][content=en_US]'
  end

  test '상세 화면은 내용으로 제목과 설명을 만들고 특수문자를 한 번만 바꾼다' do
    get "/notices/#{@notice.id}"
    assert_equal 'A & B <공지> - 제대로광고', css_select('title').text
    assert_equal '첫 줄 "내용" & 끝 둘째 줄', css_select('meta[name=description]').first['content']
    assert_select 'meta[property="og:title"][content=?]', 'A & B <공지> - 제대로광고'
  end

  test '로그인·회원·관리자 화면은 검색에 나오지 않는다' do
    %w[/login /signup /password_reset/new /admins/login].each do |path|
      get path
      assert_select 'meta[name=robots][content*=noindex]', 1, path
      assert_select 'link[rel=canonical]', 0
    end
  end

  test '첫 화면에 사이트 정보가 JSON-LD 로 들어간다' do
    get '/'
    data = JSON.parse(css_select('script[type="application/ld+json"]').text)
    assert_equal ['WebSite', '제대로광고', 'http://www.example.com/'], data.values_at('@type', 'name', 'url')
  end

  test 'robots.txt 가 사이트맵을 알려 주고 예전 .gz 주소도 이어진다' do
    get '/robots.txt'
    assert_equal 'text/plain', response.media_type
    assert_includes response.body, 'Sitemap: http://www.example.com/sitemap.xml'

    get '/sitemap.xml.gz'
    assert_redirected_to 'http://www.example.com/sitemap.xml'
  end

  test 'config/sitemap.rb 가 공개된 화면만 언어별로 담는다' do
    ENV['APP_HOST'] = 'www.example.com'
    xml = generate_sitemap
    urls = Nokogiri::XML(xml, &:strict).remove_namespaces!.css('url')
    locs = urls.map { |url| url.at_css('loc').text }
    assert_equal (PUBLIC_PATHS.size + 1) * 4, locs.size
    assert_includes locs, "https://www.example.com/notices/#{@notice.id}?locale=ja"
    assert_not_includes locs, "https://www.example.com/notices/#{@hidden.id}"

    # 화면의 canonical·hreflang 과 같은 주소여야 한다
    get '/notices', params: { locale: 'en' }
    url = urls.find { |node| node.at_css('loc').text == css_select('link[rel=canonical]').first['href'] }
    assert_equal css_select('link[rel=alternate][hreflang]').to_h { |link| [link['hreflang'], link['href']] },
                 url.css('link').to_h { |link| [link['hreflang'], link['href']] }
    assert_nil url.at_css('lastmod')
  end

  test '모든 레이아웃의 아이콘 파일이 있다' do
    %w[/ /admins/login].each do |path|
      get path
      icons = css_select('link[rel=icon], link[rel=apple-touch-icon]').map { |link| link['href'] }
      assert_equal 3, icons.size
      icons.each { |href| assert Rails.public_path.join(href[1..].split('?').first).size.positive?, href }
    end
  end

  private

  # public 의 파일을 건드리지 않게 임시 폴더에 만든다
  def generate_sitemap
    Dir.mktmpdir do |dir|
      SitemapGenerator::Sitemap.reset!
      SitemapGenerator::Sitemap.public_path = dir
      SitemapGenerator.verbose = false
      load Rails.root.join('config/sitemap.rb')
      File.read(File.join(dir, 'sitemap.xml'))
    end
  ensure
    SitemapGenerator::Sitemap.reset!
  end
end
