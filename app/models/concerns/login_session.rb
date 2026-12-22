# 회원·관리자 로그인 세션 공통. 하루 동안 요청이 없으면 끝난다
module LoginSession
  extend ActiveSupport::Concern

  TIMEOUT = 1.day
  # 요청마다 쓰지 않도록 마지막 사용 시각은 이 간격으로만 고친다
  TOUCH_INTERVAL = 1.minute

  def expired?
    updated_at < TIMEOUT.ago
  end

  def keep_alive
    touch if updated_at < TOUCH_INTERVAL.ago
  end
end
