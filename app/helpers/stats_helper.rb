module StatsHelper
  # 관리자 통계 메뉴: { type 값 => 이름 }
  def stats_menu
    %w[user market banner app receive receive_and_call].index_with { |type| t("submenu_stat_#{type}") }
  end

  # 엑셀 링크에 이어 줄 검색 조건
  def stats_search_params
    params.permit(:type, :member_type, :period, :start_date, :end_date, :date_p, :ad_type_id, :ad_log_type_id,
                  :ad_id, :market_id, :ad_id => [], :market_id => [])
  end

  def get_color(num)
    case num
    when 0
      return '#00f'      
    when 1
      return '#c0f'
    when 2
      return '#cc0'      
    when 3
      return '#0c0'      
    when 4
      return '#0cf'      
    when 5
      return '#c30'     
    when 6
      return '#60f'
    when 7
      return '#933'
    when 8
      return '#ff9'
    when 9
      return '#330'      
    else
      return '#66c'
    end
  end
  
  
  # 기간 뒤에 붙이는 표시. 주간은 그 주가 시작하는 날짜로 나온다
  def period_format(period)
    ' ~' if period == 'week'
  end
end
