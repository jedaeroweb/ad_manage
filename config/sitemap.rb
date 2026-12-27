# 검색엔진에 알려 줄 주소 목록. 배포할 때 public/sitemap.xml 이 만들어진다 (config/deploy.rb)
# 직접 만들기: bin/rails sitemap:refresh
SitemapGenerator::Sitemap.default_host = "https://#{ENV['APP_HOST'].presence || 'ad.jedaeroweb.co.kr'}"
SitemapGenerator::Sitemap.compress = false # robots.txt 에 적은 sitemap.xml 로 만든다

SitemapGenerator::Sitemap.create(include_root: false) do
  # 언어마다 따로 등록하고 서로를 hreflang 으로 가리킨다. 주소는 화면의 canonical 과 같아야 한다
  # lastmod 를 비우지 않으면 gem 이 만들 때마다 현재 시각을 넣어 검색엔진이 수정일을 믿지 않게 된다
  add_page = lambda do |path, lastmod: nil|
    paths = FrontHelper::SITE_LANGUAGES.keys.to_h { |locale| [locale, SeoHelper.localized_path(path, locale)] }
    alternates = paths.map { |locale, localized| { href: "#{SitemapGenerator::Sitemap.default_host}#{localized}", lang: locale } }
    alternates << { href: "#{SitemapGenerator::Sitemap.default_host}#{path}", lang: 'x-default' }
    paths.each_value { |localized| add localized, lastmod: lastmod, changefreq: nil, priority: nil, alternates: alternates }
  end

  [root_path, ads_path, roulette_path, store_goods_path, attendance_path, notices_path, faqs_path].each { |path| add_page.call(path) }

  [Ad.live, StoreGood.on_sale, Notice.published].each do |records|
    records.find_each { |record| add_page.call(polymorphic_path(record), lastmod: record.updated_at) }
  end
end
