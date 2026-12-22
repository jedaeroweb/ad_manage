# 요청마다 로그인한 회원(session)과 관리자(admin_session)를 담는다
class Current < ActiveSupport::CurrentAttributes
  attribute :session, :admin_session

  delegate :user, to: :session, allow_nil: true
  delegate :admin, to: :admin_session, allow_nil: true
end
