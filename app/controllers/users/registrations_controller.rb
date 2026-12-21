class Users::RegistrationsController < Devise::RegistrationsController
  def create
    rejoined = false
    super do |user|
      next unless user.persisted?

      # 회원가입 포인트. 탈퇴했다가 다시 가입한 회원에게는 주지 않는다
      rejoined = DeleteUser.left_before?(user)
      user.change_point!(PointType::SIGN_UP, PointType.find(PointType::SIGN_UP).amount) unless rejoined
    end
    flash[:notice] = t(:rejoined_without_point) if rejoined
  end

  protected

  # 앱에서만 넘어오던 필수 값은 웹 가입용 값으로 채운다
  def build_resource(hash = {})
    super
    resource.assign_attributes(nation_num: '82', service_provider: 'web', device_id: "WEB-#{SecureRandom.hex(16)}")
  end

  def sign_up_params
    params.fetch(:user, {}).permit(:username, :nickname, :email, :mobile_num, :password, :password_confirmation)
  end

  def after_sign_up_path_for(_resource)
    root_path
  end
end
