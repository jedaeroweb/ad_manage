class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception
  layout :layout
  before_action :configure_permitted_parameters, if: :devise_controller?

  def current_ability
    @current_ability ||= AdminAbility.new(current_admin)
  end

  rescue_from CanCan::AccessDenied do |exception|
    redirect_to new_admin_session_path, :notice => t(:login_first)
  end

  # 로그인 확인 같은 다른 before_action 보다 먼저 언어를 정한다
  def process_action(*)
    set_locale
    super
  end

  # ?locale= 로 고른 언어를 세션에 기억한다. 관리자 화면은 한국어만 있어서 항상 한국어로 보인다
  def set_locale
    return I18n.locale = I18n.default_locale if controller_path.start_with?('admin')

    session[:locale] = params[:locale] if site_locale?(params[:locale])
    I18n.locale = site_locale?(session[:locale]) ? session[:locale] : I18n.default_locale
  end

  def site_locale?(value)
    I18n.available_locales.map(&:to_s).include?(value.to_s)
  end

  def layout
    if(params[:no_layout])
      return nil
    else
      return 'application'
    end
  end

  protected

  # 기록용 IPv4 숫자. IPv6 는 정수 컬럼에 들어가지 않아 0 으로 남긴다
  def client_ip_number
    ip = IPAddr.new(request.remote_ip)
    ip.ipv4? ? ip.to_i : 0
  end

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up) { |u| u.permit(:login_id, :password,
                                                               :password_confirmation, :remember_me, :photo, :photo_cache, :remove_photo).except(:roles_admin__attributes) }
    devise_parameter_sanitizer.permit(:account_update) { |u| u.permit(:login_id, :password,
                                                                      :password_confirmation, :current_password, :photo, :photo_cache, :remove_photor) }
  end
end
