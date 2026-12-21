class Users::SessionsController < Devise::SessionsController
  def create
    super do |user|
      UserLoginLog.create!(user: user, client_ip: client_ip_number, flag: true)
    end
  end

  protected

  def after_sign_in_path_for(resource)
    stored_location_for(resource) || root_path
  end

  def after_sign_out_path_for(_scope)
    root_path
  end
end
