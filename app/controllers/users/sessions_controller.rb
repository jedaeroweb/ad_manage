class Users::SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[new create]
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_user_session_path, alert: t('auth.rate_limited') }

  def new
    @user = User.new
  end

  # 아이디 칸에는 아이디나 이메일을 넣는다
  def create
    login = params.dig(:user, :username).to_s
    user = User.authenticate_by(username: login, password: params.dig(:user, :password).to_s)
    if user&.flag?
      start_new_session_for user
      UserLoginLog.create!(user: user, client_ip: client_ip_number, flag: true)
      redirect_to after_authentication_url
    else
      @user = User.new(username: login)
      flash.now[:alert] = t(user ? 'auth.disabled' : 'auth.invalid')
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    terminate_session
    redirect_to root_path, status: :see_other
  end
end
