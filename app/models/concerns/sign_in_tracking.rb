# 로그인 횟수와 최근·직전 로그인 시각/IP 를 남긴다 (sign_in_count, current_sign_in_*, last_sign_in_*)
module SignInTracking
  extend ActiveSupport::Concern

  def track_sign_in!(ip)
    now = Time.current
    update_columns(sign_in_count: sign_in_count.to_i + 1,
                   last_sign_in_at: current_sign_in_at || now, last_sign_in_ip: current_sign_in_ip || ip,
                   current_sign_in_at: now, current_sign_in_ip: ip)
  end
end
