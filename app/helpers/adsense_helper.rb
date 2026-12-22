# 머리말 아래 구글 애드센스 (layouts/_ad). 운영 환경에서 .env 의 ADSENSE_CLIENT, ADSENSE_SLOT 이 모두 있을 때만 나온다
module AdsenseHelper
  # 애드센스 정책상 로그인처럼 내용이 없는 화면에는 광고를 넣지 않는다
  NO_AD_CONTROLLERS = %w[users/sessions users/registrations password_resets].freeze

  def adsense_client
    ENV['ADSENSE_CLIENT'].to_s.strip[/\Aca-pub-\d+\z/]
  end

  def adsense_slot
    ENV['ADSENSE_SLOT'].to_s.strip[/\A\d+\z/]
  end

  def adsense?
    Rails.env.production? && adsense_page? && adsense_client.present? && adsense_slot.present?
  end

  # 개발 환경에서는 광고 대신 자리만 보여준다
  def adsense_placeholder?
    Rails.env.development? && adsense_page?
  end

  private

  def adsense_page?
    NO_AD_CONTROLLERS.exclude?(controller_path)
  end
end
