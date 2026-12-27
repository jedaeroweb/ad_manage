module StatsHelper
  # 관리자 통계 메뉴: { type 값 => 이름 }
  def stats_menu
    %w[user market banner app receive receive_and_call].index_with { |type| t("submenu_stat_#{type}") }
  end

  # 엑셀 링크에 이어 줄 검색 조건
  def stats_search_params
    params.permit(:type, :member_type, :period, :start_date, :end_date, :ad_type_id, :ad_log_type_id,
                  :ad_id, :market_id, :ad_id => [], :market_id => [])
  end

  # 기본값과 다르게 건 검색 조건 수. 시작일·종료일은 하나로 센다
  def stats_applied_count
    default_log_type = params[:type] == 'receive_and_call' ? nil : '8'
    [params[:member_type].present?, params[:ad_id].present?,
     params[:ad_log_type_id].present? && params[:ad_log_type_id] != default_log_type,
     %w[week month].include?(params[:period]), (@start_date || @end_date).present?].count(true)
  end

  # 광고별 통계의 열: 광고 상세 통계로 가는 제목과 집계 컬럼
  def stats_ad_columns(ads)
    ads.map do |ad|
      label = admin_reference_label(ad)
      [link_to(truncate(label, length: 30), admin_stat_path(ad), title: label), "ad_#{ad.id}_count"]
    end
  end

  # 기간 뒤에 붙이는 표시. 주간은 그 주가 시작하는 날짜로 나온다
  def period_format(period)
    ' ~' if period == 'week'
  end
end
