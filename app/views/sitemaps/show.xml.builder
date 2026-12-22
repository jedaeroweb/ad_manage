xml.instruct!
xml.urlset xmlns: 'http://www.sitemaps.org/schemas/sitemap/0.9', 'xmlns:xhtml': 'http://www.w3.org/1999/xhtml' do
  @entries.each do |path, updated_at|
    FrontHelper::SITE_LANGUAGES.each_key do |locale|
      xml.url do
        xml.loc localized_url(path, locale)
        xml.lastmod updated_at.iso8601 if updated_at
        FrontHelper::SITE_LANGUAGES.each_key do |code|
          xml.tag! 'xhtml:link', rel: 'alternate', hreflang: code, href: localized_url(path, code)
        end
      end
    end
  end
end
