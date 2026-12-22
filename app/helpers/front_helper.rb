# 회원 화면
module FrontHelper
  WHEEL_COLORS = %w[#f4511e #ffc233 #1f2a44 #2a9d8f].freeze
  WHEEL_DARK_TEXT = '#ffc233'

  # [이름, 주소, 아이콘, 현재 화면으로 볼 컨트롤러]
  def front_menu
    [
      [t('front.menu.ads'), ads_path, :megaphone, %w[ads]],
      [t('front.menu.roulette'), roulette_path, :wheel, %w[roulette]],
      [t('front.menu.store'), store_goods_path, :package, %w[store_goods store_orders]],
      [t('front.menu.attendance'), attendance_path, :calendar_check, %w[attendances]],
      [t('front.menu.cash'), cash_requests_path, :coins, %w[cash_requests]]
    ]
  end

  # 모바일 햄버거 메뉴에서 주 메뉴 아래에 나오는 항목
  def front_sub_menu
    member = [[t('front.menu.mypage'), mypage_path, :user, %w[mypages]], [t('front.menu.points'), points_path, :coins, %w[points]],
              [t('front.menu.orders'), store_orders_path, :package, %w[store_orders]]]
    (authenticated? ? member : []) +
      [[t('front.menu.notices'), notices_path, :messages_square, %w[notices]], [t('front.menu.faqs'), faqs_path, :circle_help, %w[faqs]]]
  end

  # 언어 이름은 번역하지 않고 각 언어로 적는다
  SITE_LANGUAGES = { 'ko' => '한국어', 'en' => 'English', 'ja' => '日本語', 'zh-CN' => '简体中文' }.freeze

  # 지금 화면을 유지한 채 언어만 바꾸는 주소. 입력 오류로 다시 그린 화면(POST 등)은 입력하던 화면으로 간다
  def switch_locale_url(code)
    path, query = request.path, request.query_parameters
    unless request.get?
      referer = URI.parse(request.referer.to_s) rescue nil
      same = referer && referer.host == request.host
      path, query = same ? [referer.path, Rack::Utils.parse_nested_query(referer.query)] : ['/', {}]
    end
    "#{path.squeeze('/')}?#{query.merge('locale' => code).to_query}"
  end

  def point_text(amount)
    "#{number_with_delimiter(amount)}P"
  end

  def signed_point(amount)
    tag.span("#{'+' if amount.positive?}#{point_text(amount)}", class: amount.negative? ? 'point-minus' : 'point-plus')
  end

  # 목록·상세에 쓸 광고 이미지. 썸네일보다 광고이미지를 먼저 쓴다
  def ad_image(ad)
    file = ad.ad_file.select { |item| item.flag && item.photo.present? }.max_by { |item| item.ad_file_type_id == 2 ? 1 : 0 }
    file&.photo&.url
  end

  def good_image(good)
    good.store_good_picture.find { |picture| picture.flag && picture.photo.present? }&.photo&.large_thumb&.url
  end

  # 관리자가 입력한 주소 중 웹 주소만 링크로 쓴다
  def ad_web_url(ad)
    option = ad.ad_option
    option.web_addr if option&.web_flag && option.web_addr.to_s.match?(%r{\Ahttps?://}i)
  end

  # ---------- 룰렛 ----------
  def roulette_slot_title(setting)
    setting ? setting.title : t('front.roulette.lose')
  end

  def roulette_result_title(play)
    present = play.roulette_present.first
    return present.title if present && play.amount.zero?

    roulette_slot_title(play.roulette_setting)
  end

  # 칸을 같은 크기로 그린다. 0번 칸이 12시 방향에서 시작해 시계 방향으로 이어진다
  def roulette_wheel(slots)
    angle = 360.0 / slots.size
    parts = slots.each_with_index.map do |slot, i|
      color = WHEEL_COLORS[i % WHEEL_COLORS.size]
      color = WHEEL_COLORS[1] if slots.size > 1 && i == slots.size - 1 && color == WHEEL_COLORS[0]
      shape = slots.one? ? tag.circle(r: 98, fill: color) : tag.path(d: wheel_slice(i * angle, (i + 1) * angle), fill: color)
      text = tag.text(roulette_slot_title(slot).truncate(9), y: -72, 'text-anchor': 'middle', fill: color == WHEEL_DARK_TEXT ? '#1f2a44' : '#fff',
                                                             transform: "rotate(#{((i + 0.5) * angle).round(3)})")
      shape + text
    end
    tag.svg(safe_join(parts), viewBox: '-100 -100 200 200', class: 'wheel', 'aria-hidden': true, data: { roulette_target: 'wheel', slots: slots.size })
  end

  private

  def wheel_slice(from, to)
    x1, y1, x2, y2 = [from, to].flat_map { |degree| [98 * Math.sin(degree * Math::PI / 180), -98 * Math.cos(degree * Math::PI / 180)] }.map { |v| v.round(3) }
    "M0 0L#{x1} #{y1}A98 98 0 #{to - from > 180 ? 1 : 0} 1 #{x2} #{y2}Z"
  end
end
