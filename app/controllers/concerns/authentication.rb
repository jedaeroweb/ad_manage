# 회원 로그인 (bin/rails g authentication 이 만드는 구조). 모든 화면이 로그인을 요구하고,
# 공개 화면은 allow_unauthenticated_access 로 연다
module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :require_authentication
    helper_method :authenticated?
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, **options
    end
  end

  private
    def authenticated?
      resume_session
    end

    def require_authentication
      resume_session || request_authentication
    end

    def resume_session
      Current.session ||= find_session_by_cookie
    end

    # 하루 동안 쓰지 않았거나 이용이 중지된 회원의 세션은 끝낸다
    def find_session_by_cookie
      session = Session.includes(:user).find_by(id: cookies.signed[:session_id]) if cookies.signed[:session_id]
      return unless session

      if session.expired? || !session.user.flag?
        session.destroy
        cookies.delete(:session_id)
        return
      end
      session.keep_alive
      session
    end

    # 화면 요청은 로그인 화면으로 보내고, 로그인한 뒤 보려던 화면으로 돌아온다. JSON 요청은 401
    def request_authentication
      return head(:unauthorized) if request.format.json?

      session[:return_to_after_authenticating] = request.fullpath if request.get?
      redirect_to new_user_session_path, alert: t('auth.unauthenticated')
    end

    def after_authentication_url
      session.delete(:return_to_after_authenticating) || root_path
    end

    def start_new_session_for(user)
      user.track_sign_in!(request.remote_ip)
      user.sessions.create!(user_agent: request.user_agent, ip_address: request.remote_ip).tap do |session|
        Current.session = session
        cookies.signed.permanent[:session_id] = { value: session.id, httponly: true, same_site: :lax }
      end
    end

    def terminate_session
      Current.session&.destroy
      Current.session = nil
      cookies.delete(:session_id)
    end
end
