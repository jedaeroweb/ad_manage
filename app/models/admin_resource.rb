# 관리자에서 다루는 테이블 목록. 라우트, 사이드바, 상단 탭, 목록/상세/입력 화면이 모두 여기서 나온다.
#
# 컬럼 종류·필수 여부·관계·업로드는 DB 스키마와 모델(belongs_to, mount_uploader)에서 읽으므로
# 새 테이블은 모델을 만들고 GROUPS 에 한 줄 추가하면 된다.
#
#   actions : FULL(기본) / LOG(조회·삭제) / READ(조회만)
#   list    : 목록에 보일 컬럼 (없으면 자동)
#   locked  : 입력 화면에서 뺄 컬럼 (자동으로 채워지는 값)
#   nested  : 같은 화면에서 함께 입력하는 1:1 테이블
#   virtual : DB 컬럼이 아닌 입력 항목
#   with_id : 등록할 때 id 를 직접 고르는 테이블 (다른 테이블과 id 를 공유)
class AdminResource
  FULL = %i[index show new create edit update destroy].freeze
  LOG  = %i[index show destroy].freeze
  READ = %i[index show].freeze

  # 화면과 CSV 어디에도 내보내지 않는 컬럼
  SECRET_COLUMNS = %w[encrypted_password password_digest salt password certificate].freeze
  LABEL_COLUMNS = %w[title name username nickname cid alert].freeze
  LIST_LIMIT = 7
  # 이보다 많은 참조 테이블은 선택 상자 대신 번호로 입력한다
  OPTION_LIMIT = 200

  SIGN_IN = %w[sign_in_count current_sign_in_at last_sign_in_at current_sign_in_ip last_sign_in_ip].freeze

  GROUPS = {
    ad: [:megaphone, {
      ads: { list: %w[flag title ad_type_id sponsor_id agent_id priority created_at], nested: %i[ad_memo ad_option ad_state],
             locked: %w[admin_id ad_schedules_count ad_files_count ad_file_image_count] },
      ad_schedules: { list: %w[flag title ad_id start_time end_time expire_time] },
      ad_files: { list: %w[flag photo ad_id ad_file_type_id filesize created_at], locked: %w[filetype fileext filesize checksum] },
      ad_targets: {}, ad_target_addresses: {}, ad_target_cids: {}, ad_users: {},
      sponsors: { locked: %w[ads_count] }, ad_types: {}, ad_file_types: {}
    }],
    ad_log: [:chart, {
      ad_logs: { actions: LOG }, ad_daily_stats: { actions: LOG }, ad_log_types: {}
    }],
    point: [:coins, {
      points: {}, point_types: {}, points_ads: {},
      requests: { list: %w[request_type_id user_id request_setting_id amount bank_id account_number created_at], locked: %w[point_id amount] },
      request_settings: {}, request_types: {}, banks: {}, coupon_types: {}
    }],
    user: [:users, {
      users: { list: %w[flag username nickname email mobile_num point created_at], locked: SIGN_IN + %w[last_seen_at], virtual: %w[password] },
      user_address_books: {}, user_targets: {}, user_target_addresses: {}, user_referrals: {},
      user_point_counters: { with_id: true }, devices: {}, user_login_logs: { actions: LOG }, delete_users: {}
    }],
    store: [:package, {
      store_goods: { list: %w[flag title store_type_id sale_price stock_count order_count sale_end_time],
                     locked: %w[store_applications_count store_good_pictures_count] },
      store_good_pictures: { list: %w[flag photo title store_good_id created_at], locked: %w[filename type] },
      store_orders: { list: %w[store_order_status_id store_good_id user_id amount customer_tel shipping_flag created_at] },
      store_applications: {}, store_types: {}, store_order_statuses: {}
    }],
    roulette: [:gift, {
      roulette_plays: {}, roulette_plays_roulette_presents: {}, roulette_settings: {}, roulette_presents: {}, roulette_backgrounds: {}
    }],
    quiz: [:circle_help, {
      quizzes: {}, quiz_questions: {}, quiz_answers: {}, quiz_logs: {}, quiz_types: {}
    }],
    attendance: [:calendar_check, {
      attendance_events: {}, attendance_event_prizes: {}, attendances: {}
    }],
    community: [:messages_square, {
      notices: { nested: %i[notice_content] }, faqs: { nested: %i[faq_content] }
    }],
    app: [:app_window, {
      messages: { list: %w[msg_status msg_phone msg_text user_id msg_sendtime msg_rslttime] },
      app_logs: { actions: LOG }, app_log_types: {}, carriers: {},
      rapns_notifications: { actions: READ, list: %w[delivered failed alert device_token app created_at] },
      rapns_feedbacks: { actions: READ }, rapns_apps: { actions: READ }
    }],
    base: [:settings, {
      addresses: { list: %w[flag name parent_address_id level full_address zipcode] }, targets: {}, target_types: {},
      translations: { list: %w[record_type record_id field locale value updated_at] }
    }],
    admin: [:shield, {
      admins: { list: %w[enable name email phone last_sign_in_at created_at], locked: SIGN_IN, virtual: %w[password] },
      role_admins: {}, roles: {}, admin_pictures: {},
      admin_login_logs: { actions: READ }, admin_action_logs: { actions: READ }
    }]
  }.freeze

  Group = Struct.new(:key, :icon, :resources)
  Field = Struct.new(:name, :type, :reference, :required, :limit, keyword_init: true)

  class << self
    def groups
      @groups ||= GROUPS.map do |key, (icon, tables)|
        Group.new(key, icon, tables.map { |name, options| new(name.to_s, key, **options) })
      end
    end

    def all
      @all ||= groups.flat_map(&:resources)
    end

    def find(key)
      all.find { |resource| resource.key == key.to_s }
    end

    def for_model(model)
      all.find { |resource| resource.model_name == model.name }
    end

    def fields_for(model, names)
      references = references_of(model)
      names.filter_map do |name|
        column = model.columns_hash[name]
        next unless column

        reference = references[name]
        type = if reference then :reference
               elsif uploads_of(model).include?(name) then :file
               else column.type
               end
        Field.new(name: name, type: type, reference: reference, limit: column.limit,
                  required: !column.null && column.default.nil? && type != :boolean)
      end
    end

    # { "user_id" => belongs_to :user 의 reflection }
    def references_of(model)
      model.reflect_on_all_associations(:belongs_to).index_by { |reflection| reflection.foreign_key.to_s }
    end

    def uploads_of(model)
      model.respond_to?(:uploaders) ? model.uploaders.keys.map(&:to_s) : []
    end
  end

  attr_reader :key, :group, :model_name, :actions, :nested, :virtual

  def initialize(key, group, actions: FULL, list: nil, locked: [], nested: [], virtual: [], with_id: false)
    @key = key
    @group = group
    @model_name = key.classify
    @actions = actions
    @list = list
    @locked = locked
    @nested = nested
    @virtual = virtual
    @with_id = with_id
  end

  def model
    model_name.constantize
  end

  def singular
    key.singularize
  end

  def allow?(action)
    actions.include?(action)
  end

  # 보임/사용 여부 스위치로 쓰는 컬럼
  def toggle_column
    %w[flag enable].find { |name| model.columns_hash[name]&.type == :boolean }
  end

  def label_column
    LABEL_COLUMNS.find { |name| model.column_names.include?(name) }
  end

  def visible_columns
    model.column_names - SECRET_COLUMNS
  end

  def show_fields
    self.class.fields_for(model, visible_columns)
  end

  def list_fields
    self.class.fields_for(model, @list || default_list)
  end

  def form_fields(record)
    names = visible_columns - @locked - %w[created_at updated_at]
    names -= %w[id] unless @with_id && record.new_record?
    self.class.fields_for(model, names)
  end

  def nested_fields(association)
    nested_model = model.reflect_on_association(association).klass
    foreign_key = model.reflect_on_association(association).foreign_key.to_s
    self.class.fields_for(nested_model, nested_model.column_names - SECRET_COLUMNS - ['id', foreign_key, 'created_at', 'updated_at'])
  end

  def permitted_params(record)
    names = form_fields(record).map(&:name) + virtual
    nested.each_with_object(names.map(&:to_sym)) do |association, list|
      list << { "#{association}_attributes": [:id] + nested_fields(association).map { |field| field.name.to_sym } }
    end
  end

  def search_columns
    model.columns.select { |column| %i[string text].include?(column.type) }.map(&:name) - SECRET_COLUMNS - self.class.uploads_of(model)
  end

  # 이 테이블을 참조하는 다른 관리 테이블: [[AdminResource, foreign_key], ...]
  def children
    self.class.all.flat_map do |resource|
      self.class.references_of(resource.model).filter_map do |foreign_key, reflection|
        [resource, foreign_key] if reflection.klass.table_name == model.table_name
      end
    end
  end

  private

  def default_list
    first = [toggle_column, label_column].compact
    references = self.class.references_of(model).keys
    uploads = self.class.uploads_of(model)
    rest = model.columns.reject { |column| column.type == :text }.map(&:name) - SECRET_COLUMNS - %w[id created_at updated_at]
    names = (first + (uploads & rest) + (references & rest) + rest).uniq.first(LIST_LIMIT - 1)
    names << 'created_at' if model.column_names.include?('created_at')
    names
  end
end
