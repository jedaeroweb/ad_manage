class PasswordResetsController < ApplicationController
  allow_unauthenticated_access
  before_action :set_user, only: [:edit, :update]
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_password_reset_path, alert: t('auth.rate_limited') }

  def new
  end

  # 가입한 이메일인지 알 수 없게 결과는 항상 같은 안내로 보여 준다
  def create
    email = params[:email].to_s.strip.downcase
    user = User.find_by(email: email, flag: true) if email.present?
    send_mail(user) if user
    redirect_to new_user_session_path, notice: t(:reset_mail_sent)
  end

  def edit
  end

  def update
    values = params.require(:user).permit(:password, :password_confirmation)
    # 확인 값을 빼고 보내도 비교하도록 빈 문자열로 넘긴다
    if @user.update(password: values[:password].to_s, password_confirmation: values[:password_confirmation].to_s)
      @user.sessions.delete_all # 다른 기기의 로그인도 끝낸다
      redirect_to new_user_session_path, notice: t(:reset_done)
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  # 같은 회원에게 1분에 한 통만 보낸다
  def send_mail(user)
    key = "password_reset/#{user.id}"
    return if Rails.cache.exist?(key)

    Rails.cache.write(key, true, expires_in: 1.minute)
    UserMailer.password_reset(user).deliver_later
  end

  def set_user
    @token = params[:token].to_s
    @user = User.find_by_token_for(:password_reset, @token)
    redirect_to new_password_reset_path, alert: t(:reset_expired) unless @user
  end
end
