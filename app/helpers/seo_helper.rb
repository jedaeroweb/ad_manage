# 검색엔진과 공유 미리보기에 쓰는 정보 (layouts/_seo, config/sitemap.rb)
module SeoHelper
  # 로그인·회원 전용 화면. 검색 결과에 나오지 않게 한다
  NOINDEX_CONTROLLERS = %w[users/sessions users/registrations password_resets mypages points cash_requests store_orders].freeze
  OG_LOCALES = { 'ko' => 'ko_KR', 'en' => 'en_US', 'ja' => 'ja_JP', 'zh-CN' => 'zh_CN' }.freeze

  # 화면마다 다른 설명과 이미지. 상세 화면의 뷰에서 부른다
  def seo(description: nil, image: nil)
    # strip_tags 는 특수문자를 &amp; 처럼 바꿔 돌려주므로 되돌린다. 출력할 때 ERB 가 다시 바꾼다
    @seo_description = CGI.unescapeHTML(strip_tags(description.to_s).to_str).squish.presence
    @seo_image = image.presence
  end

  def seo_index?
    NOINDEX_CONTROLLERS.exclude?(controller_path)
  end

  def seo_title
    safe_join([content_for(:title), t(:service_name)].compact_blank, ' - ')
  end

  def seo_description
    text = @seo_description || t(controller_name, scope: 'front.seo', default: '').presence || t('front.meta_description', name: t(:service_name))
    text.truncate(150)
  end

  def seo_image
    @seo_image ? URI.join(site_url, @seo_image).to_s : site_url('/og-image.png')
  rescue URI::InvalidURIError
    site_url('/og-image.png')
  end

  # 대표 주소. APP_HOST 가 있으면 다른 도메인으로 들어와도 하나로 모은다
  def site_url(path = '/')
    base = ENV['APP_HOST'].present? ? "https://#{ENV['APP_HOST']}" : request.base_url
    "#{base}#{path}"
  end

  # 언어별 경로. 한국어는 locale 을 붙이지 않은 주소가 대표다. 사이트맵과 canonical 이 같은 주소를 쓴다
  def self.localized_path(path, locale, page = nil)
    query = { locale: (locale.to_s unless locale.to_s == I18n.default_locale.to_s), page: (page if page.to_i > 1) }.compact
    path + (query.any? ? "?#{query.to_query}" : '')
  end

  def localized_url(path, locale, page = nil)
    site_url(SeoHelper.localized_path(path, locale, page))
  end

  def seo_json_ld
    data = { '@context': 'https://schema.org', '@type': 'WebSite', name: t(:service_name), url: site_url, inLanguage: I18n.locale.to_s }
    tag.script(json_escape(data.to_json).html_safe, type: 'application/ld+json')
  end
end
