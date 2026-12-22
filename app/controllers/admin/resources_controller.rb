# 모든 관리 테이블의 목록/상세/등록/수정/삭제. 어떤 테이블인지는 라우트의 defaults(resource)로 정해진다 (AdminResource)
class Admin::ResourcesController < Admin::AdminController
  skip_load_and_authorize_resource

  PER_PAGE = 20
  CSV_LIMIT = 50_000

  before_action :set_resource
  before_action :authorize_resource
  before_action :set_record, only: %i[show edit update destroy toggle_enable]

  def index
    scope = filtered_scope
    respond_to do |format|
      format.html do
        @count = scope.count
        @records = scope.includes(list_associations).order(id: :desc).page(params[:page]).per(PER_PAGE)
      end
      format.csv do
        send_data helpers.admin_csv(@resource, scope.order(id: :desc).limit(CSV_LIMIT)),
                  filename: "#{@resource.key}-#{Time.zone.today}.csv", type: 'text/csv; charset=utf-8'
      end
    end
  end

  def show
  end

  def new
    @record = @resource.model.new
    # 상세 화면의 "연결된 데이터"에서 넘어온 경우 참조 값을 미리 채운다
    @resource.form_fields(@record).select(&:reference).each do |field|
      @record[field.name] = params[field.name] if params[field.name].present?
    end
    build_nested
  end

  def edit
    build_nested
  end

  def create
    @record = @resource.model.new
    @record.assign_attributes(record_params)
    prepare_new_record

    if save_record
      redirect_to helpers.admin_record_path(@record), notice: model_label + t(:message_success_insert)
    else
      build_nested
      render :new, status: :unprocessable_entity
    end
  end

  def update
    @record.assign_attributes(record_params)

    if save_record
      redirect_to helpers.admin_record_path(@record), notice: model_label + t(:message_success_update)
    else
      build_nested
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    reason = destroy_blocked_reason
    return redirect_to(helpers.admin_record_path(@record), alert: reason) if reason

    @record.is_a?(User) ? @record.archive_and_destroy! : @record.destroy!
    redirect_to helpers.admin_list_path(@resource), notice: model_label + t(:message_success_delete)
  end

  # 목록의 스위치. 예전 데이터가 다른 항목의 검증에 걸려도 켜고 끌 수 있게 이 컬럼만 저장한다
  def toggle_enable
    column = @resource.toggle_column
    return head(:not_found) unless column

    value = ActiveModel::Type::Boolean.new.cast(params[:enable])
    return render(json: { errors: [t(:admin_self_protected)] }, status: :unprocessable_entity) if !value && own_account?

    @record.update_attribute(column, value)
    render json: { id: @record.id, enable: @record[column] }
  end

  private

  def set_resource
    @resource = AdminResource.find(params[:resource])
  end

  def authorize_resource
    action = { 'index' => :read, 'show' => :read, 'new' => :create, 'create' => :create, 'destroy' => :delete }
    authorize! action.fetch(action_name, :update), @resource.model
  end

  def set_record
    @record = @resource.model.find(params[:id])
  end

  def model_label
    @resource.model.model_name.human
  end

  def list_associations
    @resource.list_fields.filter_map { |field| field.reference&.name }
  end

  def record_params
    permitted = params.fetch(@resource.model.model_name.param_key, {}).permit(*@resource.permitted_params(@record))
    # 비밀번호를 비워 두면 기존 비밀번호를 유지한다
    permitted.delete(:password) if permitted[:password].blank?
    permitted
  end

  def build_nested
    @resource.nested.each { |name| @record.public_send("build_#{name}") unless @record.public_send(name) }
  end

  def prepare_new_record
    case @record
    when Ad
      @record.admin_id = Current.admin.id
    when User
      @record.device_id = SecureRandom.hex(16).upcase if @record.device_id.blank?
    when Request
      @record.amount = @record.request_setting&.amount
    end
  end

  def save_record
    @record.valid?
    merge_reference_errors
    add_schema_errors
    return false if @record.errors.any?

    # 현금전환 신청은 포인트 차감과 함께 남긴다
    @record.is_a?(Request) && @record.new_record? ? @record.submit! : @record.save!
    true
  rescue User::NotEnoughPoint => e
    @record.errors.add(:user_id, e.message)
    false
  rescue ActiveRecord::RecordInvalid => e
    @record.errors.add(:base, e.message) if @record.errors.empty?
    false
  rescue ActiveRecord::RecordNotUnique
    @record.errors.add(:base, :taken)
    false
  end

  # belongs_to 의 "must exist"(user)를 입력 항목(user_id) 오류로 옮긴다
  def merge_reference_errors
    AdminResource.references_of(@resource.model).each do |foreign_key, reflection|
      next if @record.errors[reflection.name].empty?

      @record.errors.delete(reflection.name)
      @record.errors.add(foreign_key, :blank) if @record.errors[foreign_key].empty?
    end
  end

  # 모델에 검증이 없어도 DB 제약(NOT NULL, 길이)을 어기는 값은 500 대신 입력 오류로 돌려준다
  def add_schema_errors
    @resource.form_fields(@record).each do |field|
      next if @record.errors[field.name].any?

      value = @record.public_send(field.name)
      if @resource.model.columns_hash[field.name].null == false && (field.type == :file ? value.blank? : value.nil?)
        @record.errors.add(field.name, :blank)
      elsif field.limit && value.is_a?(String) && value.length > field.limit
        @record.errors.add(field.name, :too_long, count: field.limit)
      end
    end
  end

  def own_account?
    @record.is_a?(Admin) && @record.id == Current.admin.id
  end

  # 모델이 함께 지우지 않는 하위 데이터가 남아 있으면 삭제를 막는다. 회원은 탈퇴 처리라 기록을 남기고 지운다
  def destroy_blocked_reason
    return t(:admin_self_protected) if own_account?
    return if @record.is_a?(User)

    handled = @resource.model.reflect_on_all_associations.select { |r| r.options[:dependent] && !r.options[:through] }.map { |r| r.klass.table_name }
    remaining = @resource.children.filter_map do |child, foreign_key|
      next if handled.include?(child.model.table_name)

      count = child.model.where(foreign_key => @record.id).count
      "#{child.model.model_name.human} #{count}" if count.positive?
    end
    t(:admin_delete_blocked, list: remaining.join(', ')) if remaining.any?
  end

  def filtered_scope
    model = @resource.model
    scope = model.all

    @filters = AdminResource.fields_for(model, model.column_names).select(&:reference)
    @filters.each { |field| scope = scope.where(field.name => params[field.name]) if params[field.name].present? }

    toggle = @resource.toggle_column
    scope = scope.where(toggle => params[toggle] == '1') if toggle && params[toggle].present?

    if model.column_names.include?('created_at')
      from, to = parse_date(params[:start_date]), parse_date(params[:end_date])
      scope = scope.where(model.arel_table[:created_at].gteq(from.beginning_of_day)) if from
      scope = scope.where(model.arel_table[:created_at].lteq(to.end_of_day)) if to
    end

    params[:q].present? ? search(scope, params[:q].to_s.strip) : scope
  end

  def search(scope, word)
    model = @resource.model
    conditions = @resource.search_columns.map { |name| like(model, name, word) }
    conditions << model.arel_table[:id].eq(word.to_i) if word.match?(/\A\d{1,18}\z/)

    # 회원이 연결된 테이블은 로그인 ID·전화번호로도 찾는다
    AdminResource.references_of(model).each do |foreign_key, reflection|
      next unless reflection.klass == User

      users = User.where(like(User, 'username', word).or(like(User, 'mobile_num', word))).select(:id)
      conditions << model.arel_table[foreign_key].in(users.arel)
    end
    conditions.any? ? scope.where(conditions.reduce(:or)) : scope.none
  end

  def like(model, column, word)
    model.arel_table[column].matches("%#{model.sanitize_sql_like(word)}%", '\\')
  end

  def parse_date(value)
    Date.iso8601(value.to_s)
  rescue ArgumentError
    nil
  end
end
