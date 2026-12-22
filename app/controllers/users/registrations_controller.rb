class Users::RegistrationsController < ApplicationController
  allow_unauthenticated_access

  def new
    @user = User.new
  end

  # 가입하면 바로 로그인된다
  def create
    # 앱에서만 넘어오던 필수 값은 웹 가입용 값으로 채운다
    @user = User.new(sign_up_params.merge(nation_num: '82', service_provider: 'web', device_id: "WEB-#{SecureRandom.hex(16)}"))
    return render(:new, status: :unprocessable_entity) unless @user.save

    # 회원가입 포인트. 탈퇴했다가 다시 가입한 회원에게는 주지 않는다
    rejoined = DeleteUser.left_before?(@user)
    @user.change_point!(PointType::SIGN_UP, PointType.find(PointType::SIGN_UP).amount) unless rejoined
    start_new_session_for @user
    redirect_to root_path, notice: t(rejoined ? :rejoined_without_point : 'auth.signed_up')
  end

  private

  def sign_up_params
    params.fetch(:user, {}).permit(:username, :nickname, :email, :mobile_num, :password, :password_confirmation)
  end
end
