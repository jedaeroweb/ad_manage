# 검색엔진용 /robots.txt, 애드센스용 /ads.txt. 사이트맵은 config/sitemap.rb 에서 만든다
class SitemapsController < ApplicationController
  allow_unauthenticated_access

  def robots
    render plain: "User-agent: *\nAllow: /\n\nSitemap: #{helpers.site_url('/sitemap.xml')}\n"
  end

  # 이 사이트에 광고를 팔 수 있는 애드센스 계정. 마지막 값은 구글의 공통 인증 번호다
  def ads
    render plain: "google.com, pub-5400903051441488, DIRECT, f08c47fec0942fa0\n"
  end
end
