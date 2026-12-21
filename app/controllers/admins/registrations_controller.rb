class Admins::RegistrationsController < Devise::RegistrationsController
  skip_before_action :require_no_authentication, only: %i[new create cancel]
  before_action :hide_from_guest, only: %i[new create cancel]
  layout -> { %w[edit update].include?(action_name) ? 'admin/application' : 'admin/login' }
  # GET /admins
  # GET /admins.json
  def index
    @admins = Admin.where('parent_id is null').order('id desc').page(params[:page]).per(10)

    respond_to do |format|
      format.html # index.html.erb
      format.json { render :json => @admins }
    end
  end

  # 관리자 등록은 관리자 메뉴의 등록 화면을 쓴다 (권한이 없으면 거기서 403).
  # 로그인하지 않았으면 주소가 없는 것처럼 404
  def new
    redirect_to new_admin_admin_path
  end

  def create
    redirect_to new_admin_admin_path
  end

  # 로그인한 관리자 본인의 정보 수정. 권한과 관계없이 누구나 쓸 수 있다
  def edit
    resource.build_admin_picture unless resource.admin_picture
  end

  # 본인 계정은 지울 수 없다 (관리자 목록 화면과 같은 규칙)
  def destroy
    redirect_to edit_admin_registration_path, alert: t(:admin_self_protected)
  end

  protected

  def hide_from_guest
    render file: Rails.root.join('public/404.html'), status: :not_found, layout: false, content_type: 'text/html' unless admin_signed_in?
  end

  # 사진은 새 파일을 골랐거나 삭제를 누른 때만 바꾼다
  def account_update_params
    values = params.require(:admin).permit(:name, :email, :phone, :password, :password_confirmation, :current_password,
                                           admin_picture_attributes: %i[picture _destroy])
    picture = values.delete(:admin_picture_attributes) || {}
    current = resource.admin_picture
    if picture[:picture].present?
      values[:admin_picture_attributes] = { id: current&.id, picture: picture[:picture] }.compact
    elsif picture[:_destroy] == '1' && current
      values[:admin_picture_attributes] = { id: current.id, _destroy: '1' }
    end
    values
  end

  def after_update_path_for(_resource)
    edit_admin_registration_path
  end
end
