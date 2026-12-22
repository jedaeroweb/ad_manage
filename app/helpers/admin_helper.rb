module AdminHelper
  # ---------- 주소 ----------
  def admin_list_path(resource, options = {})
    public_send("admin_#{resource.key}_path", options)
  end

  def admin_record_path(record, resource = AdminResource.for_model(record.class))
    public_send("admin_#{resource.singular}_path", record)
  end

  def admin_edit_path(resource, record)
    public_send("edit_admin_#{resource.singular}_path", record)
  end

  def admin_new_path(resource, options = {})
    public_send("new_admin_#{resource.singular}_path", options)
  end

  def admin_toggle_path(resource, record)
    public_send("toggle_enable_admin_#{resource.singular}_path", record)
  end

  # ---------- 권한 ----------
  def admin_can?(action, resource)
    route_action = { create: :create, update: :update, delete: :destroy }.fetch(action, :index)
    resource.allow?(route_action) && can?(action, resource.model)
  end

  # 볼 수 있는 테이블만 남긴 메뉴: [[Group, [AdminResource, ...]], ...]
  def admin_menu
    @admin_menu ||= AdminResource.groups.filter_map do |group|
      resources = group.resources.select { |resource| admin_can?(:read, resource) }
      [group, resources] if resources.any?
    end
  end

  # 메뉴 배지: 아직 처리하지 않은 현금전환 신청 수
  def admin_pending_requests
    @admin_pending_requests ||= can?(:read, Request) ? Request.pending.count : 0
  end

  # 현재 목록의 검색 조건 (빈 값 제외)
  def admin_filter_params(references_only: false)
    names = @filters.map(&:name)
    names += ['q', 'start_date', 'end_date', @resource.toggle_column].compact unless references_only
    request.query_parameters.slice(*names).compact_blank
  end

  # ---------- 값 표시 ----------
  def admin_numeric?(field)
    %i[integer float decimal].include?(field.type)
  end

  # 내용 길이가 일정한 칸(번호·스위치·숫자·날짜·전화번호)은 내용만큼만 차지하고, 남는 폭은 제목 같은 칸이 쓴다
  def admin_cell_class(field)
    return 'col-fit text-end' if admin_numeric?(field)

    'col-fit' if %i[boolean datetime date].include?(field.type) || field.name.match?(/phone|mobile_num|_tel\z/)
  end

  # 제목·이름이 있으면 그 값, 없으면 "#번호"
  def admin_reference_label(record)
    column = AdminResource.for_model(record.class)&.label_column
    (record[column].presence if column) || "##{record.id}"
  end

  def admin_text(record, field)
    value = record[field.name]
    case
    when value.nil? then ''
    when field.name == 'client_ip' && value.is_a?(Integer) then integer_to_ip(value)
    when field.type == :datetime then value.in_time_zone.strftime('%Y-%m-%d %H:%M')
    when field.type == :boolean then value ? t(:flag_yes) : t(:flag_no)
    else value.to_s
    end
  end

  def admin_value(record, field)
    case field.type
    when :reference then admin_reference(record, field)
    when :file then admin_upload(record, field)
    when :boolean
      return '-' if record[field.name].nil?

      tag.span(admin_text(record, field), class: "badge rounded-pill #{record[field.name] ? 'text-bg-success' : 'text-bg-secondary'}")
    when :integer, :float, :decimal
      return '-' if record[field.name].nil?
      return admin_text(record, field) if field.name == 'client_ip' || field.name == 'id'

      number_with_delimiter(record[field.name])
    else admin_text(record, field).presence || '-'
    end
  end

  def admin_reference(record, field)
    id = record[field.name]
    return '-' if id.blank? || (id.zero? && field.reference.klass == Address)

    target = record.public_send(field.reference.name)
    return "##{id}" unless target

    resource = AdminResource.for_model(target.class)
    label = admin_reference_label(target)
    resource && admin_can?(:read, resource) ? link_to(label, admin_record_path(target)) : label
  end

  def admin_upload(record, field)
    uploader = record.public_send(field.name)
    return '-' if uploader.blank?

    if uploader.path.to_s.match?(/\.(png|jpe?g|gif|webp)\z/i)
      link_to(image_tag(uploader.url, class: 'admin-thumb', alt: ''), uploader.url, target: '_blank', rel: 'noopener')
    else
      link_to(record[field.name], uploader.url, target: '_blank', rel: 'noopener')
    end
  end

  # 참조 선택 목록. 너무 많으면 nil (번호로 입력)
  def admin_reference_options(field)
    @admin_reference_options ||= {}
    klass = field.reference.klass
    @admin_reference_options.fetch(klass.name) do |name|
      records = klass.order(:id).limit(AdminResource::OPTION_LIMIT + 1).to_a
      @admin_reference_options[name] =
        records.size > AdminResource::OPTION_LIMIT ? nil : records.map { |r| [admin_reference_label(r), r.id] }
    end
  end

  def admin_csv(resource, records)
    require 'csv'
    fields = resource.show_fields
    body = CSV.generate do |csv|
      csv << fields.map { |field| resource.model.human_attribute_name(field.name) }
      records.each { |record| csv << fields.map { |field| csv_safe(admin_text(record, field)) } }
    end
    "\uFEFF#{body}" # 엑셀에서 한글이 깨지지 않게 BOM 을 붙인다
  end

  # Lucide 아이콘 (MIT). 필요한 것만 인라인 SVG로 둔다.
  LUCIDE_ICONS = {
    languages: '<path d="m5 8 6 6"/><path d="m4 14 6-6 2-3"/><path d="M2 5h12"/><path d="M7 2h1"/><path d="m22 22-5-10-5 10"/><path d="M14 18h6"/>',
    check: '<path d="M20 6 9 17l-5-5"/>',
    chevron_up: '<path d="m18 15-6-6-6 6"/>',
    menu: '<path d="M4 6h16"/><path d="M4 12h16"/><path d="M4 18h16"/>',
    user: '<circle cx="12" cy="8" r="5"/><path d="M20 21a8 8 0 0 0-16 0"/>',
    home: '<path d="M15 21v-8a1 1 0 0 0-1-1h-4a1 1 0 0 0-1 1v8"/><path d="M3 10a2 2 0 0 1 .709-1.528l7-5.999a2 2 0 0 1 2.582 0l7 5.999A2 2 0 0 1 21 10v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/>',
    wheel: '<circle cx="12" cy="12" r="10"/><path d="M12 2v20"/><path d="M2 12h20"/><path d="m4.93 4.93 14.14 14.14"/><path d="m19.07 4.93-14.14 14.14"/>',
    search: '<circle cx="11" cy="11" r="8"/><path d="m21 21-4.3-4.3"/>',
    sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2"/><path d="M12 20v2"/><path d="m4.93 4.93 1.41 1.41"/><path d="m17.66 17.66 1.41 1.41"/><path d="M2 12h2"/><path d="M20 12h2"/><path d="m6.34 17.66-1.41 1.41"/><path d="m19.07 4.93-1.41 1.41"/>',
    moon: '<path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z"/>',
    log_in: '<path d="m10 17 5-5-5-5"/><path d="M15 12H3"/><path d="M15 3h4a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2h-4"/>',
    log_out: '<path d="m16 17 5-5-5-5"/><path d="M21 12H9"/><path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/>',
    layout_dashboard: '<rect width="7" height="9" x="3" y="3" rx="1"/><rect width="7" height="5" x="14" y="3" rx="1"/><rect width="7" height="9" x="14" y="12" rx="1"/><rect width="7" height="5" x="3" y="16" rx="1"/>',
    external_link: '<path d="M15 3h6v6"/><path d="M10 14 21 3"/><path d="M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"/>',
    package: '<path d="M11 21.73a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73z"/><path d="M12 22V12"/><path d="m3.3 7 7.703 4.734a2 2 0 0 0 1.994 0L20.7 7"/><path d="m7.5 4.27 9 5.15"/>',
    app_window: '<rect x="2" y="4" width="20" height="16" rx="2"/><path d="M10 4v4"/><path d="M2 8h20"/><path d="M6 4v4"/>',
    users: '<path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M22 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/>',
    messages_square: '<path d="M14 9a2 2 0 0 1-2 2H6l-4 4V4a2 2 0 0 1 2-2h8a2 2 0 0 1 2 2z"/><path d="M18 9h2a2 2 0 0 1 2 2v11l-4-4h-6a2 2 0 0 1-2-2v-1"/>',
    settings: '<path d="M20 7h-9"/><path d="M14 17H5"/><circle cx="17" cy="17" r="3"/><circle cx="7" cy="7" r="3"/>',
    gift: '<rect x="3" y="8" width="18" height="4" rx="1"/><path d="M12 8v13"/><path d="M19 12v7a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2v-7"/><path d="M7.5 8a2.5 2.5 0 0 1 0-5A4.8 8 0 0 1 12 8a4.8 8 0 0 1 4.5-5 2.5 2.5 0 0 1 0 5"/>',
    megaphone: '<path d="m3 11 18-5v12L3 14v-3z"/><path d="M11.6 16.8a3 3 0 1 1-5.8-1.6"/>',
    chart: '<path d="M3 3v16a2 2 0 0 0 2 2h16"/><path d="M18 17V9"/><path d="M13 17V5"/><path d="M8 17v-3"/>',
    coins: '<circle cx="8" cy="8" r="6"/><path d="M18.09 10.37A6 6 0 1 1 10.34 18"/><path d="M7 6h1v4"/><path d="m16.71 13.88.7.71-2.82 2.82"/>',
    calendar_check: '<path d="M8 2v4"/><path d="M16 2v4"/><rect width="18" height="18" x="3" y="4" rx="2"/><path d="M3 10h18"/><path d="m9 16 2 2 4-4"/>',
    circle_help: '<circle cx="12" cy="12" r="10"/><path d="M9.09 9a3 3 0 0 1 5.83 1c0 2-3 3-3 3"/><path d="M12 17h.01"/>',
    shield: '<path d="M20 13c0 5-3.5 7.5-7.66 8.95a1 1 0 0 1-.67-.01C7.5 20.5 4 18 4 13V6a1 1 0 0 1 1-1c2 0 4.5-1.2 6.24-2.72a1.17 1.17 0 0 1 1.52 0C14.51 3.81 17 5 19 5a1 1 0 0 1 1 1z"/>'
  }.freeze

  def lucide_icon(name, size: 18, css: nil)
    tag.svg(LUCIDE_ICONS.fetch(name).html_safe,
            xmlns: 'http://www.w3.org/2000/svg', width: size, height: size, viewBox: '0 0 24 24',
            fill: 'none', stroke: 'currentColor', 'stroke-width': 2, 'stroke-linecap': 'round',
            'stroke-linejoin': 'round', class: ['lucide-icon', css].compact.join(' '), 'aria-hidden': true)
  end

  private

  def integer_to_ip(value)
    value.between?(0, 0xffffffff) ? IPAddr.new(value, Socket::AF_INET).to_s : value.to_s
  end

  # 엑셀이 수식으로 실행할 수 있는 값은 글자로 읽히게 한다 (전화번호·음수는 그대로)
  def csv_safe(text)
    text.match?(/\A[=@\t\r]|\A[+-](?![\d\s().-]*\z)/) ? "'#{text}" : text
  end
end
