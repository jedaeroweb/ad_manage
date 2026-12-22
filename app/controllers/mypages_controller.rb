class MypagesController < ApplicationController

  def show
    @points = Point.where(user_id: Current.user.id).includes(point_type: :translations).order(id: :desc).limit(5)
    @order_count = StoreOrder.where(user_id: Current.user.id).count
    @request_count = Request.where(user_id: Current.user.id).count
    @attendance_count = Attendance.where(user_id: Current.user.id, today: Date.current.all_month).count
  end

  def edit
    @user = find_user
  end

  def update
    @user = find_user
    @user.assign_attributes(params.require(:user).permit(:nickname, :email, :mobile_num))
    return render(:edit, status: :unprocessable_entity) unless @user.save(context: :profile)

    redirect_to mypage_path, notice: t(:profile_updated)
  end

  def password
    @user = find_user
    values = params.require(:user).permit(:current_password, :password, :password_confirmation)
    valid = @user.valid_password?(values[:current_password])
    @user.assign_attributes(password: values[:password].to_s, password_confirmation: values[:password_confirmation].to_s)

    if valid && @user.save
      # 지금 로그인은 유지하고 다른 기기의 로그인은 끝낸다
      @user.sessions.where.not(id: Current.session.id).delete_all
      redirect_to mypage_path, notice: t(:password_updated)
    else
      @user.errors.add(:current_password, :invalid) unless valid
      render :edit, status: :unprocessable_entity
    end
  end

  def withdraw
    prepare_withdraw
  end

  def destroy
    user = find_user
    unless user.valid_password?(params[:current_password])
      flash.now[:alert] = t(:withdraw_wrong_password)
      prepare_withdraw
      return render(:withdraw, status: :unprocessable_entity)
    end

    user.withdraw!
    terminate_session
    redirect_to root_path, notice: t(:withdraw_done)
  rescue User::WithdrawBlocked => e
    redirect_to withdraw_mypage_path, alert: e.message
  end

  private

  def prepare_withdraw
    @pending = Request.pending.where(user_id: Current.user.id).exists?
  end

  # 저장에 실패한 값이 머리말의 Current.user 에 섞이지 않게 따로 읽는다
  def find_user
    User.find(Current.user.id)
  end
end
