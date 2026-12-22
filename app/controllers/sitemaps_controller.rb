# 검색엔진용 /robots.txt 와 /sitemap.xml, 애드센스용 /ads.txt
class SitemapsController < ApplicationController
  allow_unauthenticated_access
  PATHS = %w[/ /ads /roulette /store_goods /attendance /notices /faqs].freeze
  LIMIT = 3000 # 종류마다. 언어 네 개를 곱해도 사이트맵 한도(5만 개)를 넘지 않는다

  def show
    records = [Ad.live, StoreGood.on_sale, Notice.published]
    @entries = PATHS.map { |path| [path, nil] } +
               records.flat_map { |scope| scope.order(id: :desc).limit(LIMIT).map { |record| [polymorphic_path(record), record.updated_at] } }
    render formats: :xml, layout: false
  end

  def robots
    render plain: "User-agent: *\nAllow: /\n\nSitemap: #{helpers.site_url('/sitemap.xml')}\n"
  end

  # 이 사이트에 광고를 팔 수 있는 애드센스 계정. 마지막 값은 구글의 공통 인증 번호다
  def ads
    client = helpers.adsense_client
    return head(:not_found) unless client

    render plain: "google.com, #{client.delete_prefix('ca-')}, DIRECT, f08c47fec0942fa0\n"
  end
end
