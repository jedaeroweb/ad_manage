module Admin::SearchDate
  DATE_FORMATS = ['%Y-%m-%d', '%m/%d/%Y'].freeze

  protected

  # 검색 기간의 시작·끝 시각. 비어 있거나 날짜가 아니면 전체 기간으로 본다
  def change_date(value, end_date = true)
    date = parse_search_date(value)
    if end_date
      @end_date = date&.iso8601
      (date || Date.current).end_of_day
    else
      @start_date = date&.iso8601
      (date || Date.new(1971, 1, 1)).beginning_of_day
    end
  end

  def parse_search_date(value)
    DATE_FORMATS.each do |format|
      return Date.strptime(value.to_s, format)
    rescue Date::Error
      next
    end
    nil
  end
end
