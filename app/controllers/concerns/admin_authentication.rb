# 관리자 로그인. 회원 로그인(Authentication)과 같은 구조로 admin_sessions 와 admin_session_id 쿠키를 쓴다.
# 관리자 화면 컨트롤러는 before_action :require_admin_authentication 을 건다
module AdminAuthentication
  extend ActiveSupport::Concern

  included do
    helper_method :admin_authenticated?
  end

  private
    def admin_authenticated?
      resume_admin_session
    end

    def require_admin_authentication
      resume_admin_session || request_admin_authentication
    end

    def resume_admin_session
      Current.admin_session ||= find_admin_session_by_cookie
    end

    # 하루 동안 쓰지 않았거나 사용이 "중지"된 관리자의 세션은 끝낸다
    def find_admin_session_by_cookie
      session = AdminSession.includes(:admin).find_by(id: cookies.signed[:admin_session_id]) if cookies.signed[:admin_session_id]
      return unless session

      if session.expired? || !session.admin.enable?
        session.destroy
        cookies.delete(:admin_session_id)
        return
      end
      session.keep_alive
      session
    end

    def request_admin_authentication
      return head(:unauthorized) if request.format.json?

      redirect_to new_admin_session_path
    end

    def start_new_admin_session_for(admin)
      admin.track_sign_in!(request.remote_ip)
      admin.admin_sessions.create!(user_agent: request.user_agent, ip_address: request.remote_ip).tap do |session|
        Current.admin_session = session
        cookies.signed.permanent[:admin_session_id] = { value: session.id, httponly: true, same_site: :lax }
      end
    end

    def terminate_admin_session
      Current.admin_session&.destroy
      Current.admin_session = nil
      cookies.delete(:admin_session_id)
    end

    # CanCanCan 권한은 로그인한 관리자 기준이다
    def current_ability
      @current_ability ||= AdminAbility.new(Current.admin)
    end
end
