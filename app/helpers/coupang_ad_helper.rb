# 머리말 아래 쿠팡 파트너스 배너 (layouts/_ad). 운영 환경에서만 나온다
module CoupangAdHelper
  COUPANG_AD_OPTIONS = {
    id: 1070751, template: 'carousel', trackingCode: 'AF6308864', width: '1296', height: '140', tsource: ''
  }.freeze

  # 로그인처럼 내용이 없는 화면에는 광고를 넣지 않는다
  NO_AD_CONTROLLERS = %w[users/sessions users/registrations password_resets].freeze

  def coupang_ad?
    Rails.env.production? && coupang_ad_page?
  end

  # 개발 환경에서는 광고 대신 자리만 보여준다
  def coupang_ad_placeholder?
    Rails.env.development? && coupang_ad_page?
  end

  private

  def coupang_ad_page?
    NO_AD_CONTROLLERS.exclude?(controller_path)
  end
end
