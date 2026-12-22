class Admins::SessionsController < ApplicationController
  allow_unauthenticated_access
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_admin_session_path, alert: t('auth.rate_limited') }
  layout 'admin/login'

  def new
    @admin = Admin.new
  end

  def create
    admin = Admin.authenticate_by(email: params.dig(:admin, :email).to_s, password: params.dig(:admin, :password).to_s)
    if admin&.enable?
      start_new_admin_session_for admin
      redirect_to admin_path
    else
      @admin = Admin.new(email: params.dig(:admin, :email))
      flash.now[:alert] = t(admin ? 'auth.disabled' : 'auth.invalid_email')
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    terminate_admin_session
    redirect_to new_admin_session_path, status: :see_other
  end
end
