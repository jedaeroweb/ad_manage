# 로그인한 관리자 본인의 정보 수정. 권한과 관계없이 누구나 쓸 수 있다
class Admins::ProfilesController < ApplicationController
  allow_unauthenticated_access
  before_action :require_admin_authentication
  before_action :set_admin
  layout 'admin/application'

  def edit
    @admin.build_admin_picture unless @admin.admin_picture
  end

  def update
    values = profile_params
    current_password = values.delete(:current_password)

    if @admin.authenticate(current_password.to_s)
      if @admin.update(values)
        redirect_to edit_admin_profile_path, notice: t('auth.profile_updated')
      else
        render :edit, status: :unprocessable_entity
      end
    else
      @admin.assign_attributes(values)
      @admin.valid?
      @admin.errors.add(:current_password, current_password.blank? ? :blank : :invalid)
      render :edit, status: :unprocessable_entity
    end
  end

  private

  # 저장에 실패한 값이 머리말의 관리자 정보에 섞이지 않게 따로 읽는다
  def set_admin
    @admin = Admin.find(Current.admin.id)
  end

  # 사진은 새 파일을 골랐거나 삭제를 누른 때만 바꾼다
  def profile_params
    values = params.require(:admin).permit(:name, :email, :phone, :password, :password_confirmation, :current_password,
                                           admin_picture_attributes: %i[picture _destroy])
    values.extract!(:password, :password_confirmation) if values[:password].blank? # 비워 두면 비밀번호를 바꾸지 않는다
    picture = values.delete(:admin_picture_attributes) || {}
    current = @admin.admin_picture
    if picture[:picture].present?
      values[:admin_picture_attributes] = { id: current&.id, picture: picture[:picture] }.compact
    elsif picture[:_destroy] == '1' && current
      values[:admin_picture_attributes] = { id: current.id, _destroy: '1' }
    end
    values
  end
end
