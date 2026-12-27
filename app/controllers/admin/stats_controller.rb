class Admin::StatsController < Admin::AdminController
  include Admin::SearchDate

  # 화면 종류별 광고 유형: [ad_types.file_prefix, 그 유형이 없을 때 쓸 id]
  AD_TYPES = { 'banner' => ['ad_banner', 1], 'receive' => ['ad_call', 2], 'receive_and_call' => ['ad_call', 2], 'app' => ['ad_list', 6] }.freeze

  load_and_authorize_resource
  skip_load_and_authorize_resource :only => [:all,:show]
  
  def initialize(*params)
    super(*params)
    
    @category=t(:menu_stats)
    @sub_menu=t(:submenu_stats)
    @controller_name=t('activerecord.models.stats')
  end
  
  # GET /stats
  # GET /stats.json
  def index
    
    unless params[:per_page].present?
      params[:per_page]=20        
    end
    
    if params[:format]=='xls'
      params[:page]=nil      
      params[:per_page]=50000
    end
    
    case params[:type]
    when 'market'
      template='admin/stats/market'
      @sub_menu=t(:submenu_stat_market)
      @controller_name=t(:submenu_stat_market)
      @script='stats/index_market'      
      market  
    when 'user', nil, ''
      template='admin/stats/user'
      @sub_menu=t(:submenu_stat_user)
      @controller_name=t(:submenu_stat_user)
      @script='stats/index_user'      
      user
    when 'receive'
      template='admin/stats/receive'  
      @sub_menu=t(:submenu_stat_receive)
      @controller_name=t(:submenu_stat_receive)
      @script='stats/index_ad'            
      app_and_banner
    when 'receive_and_call'
      template='admin/stats/receive_and_call'     
      @sub_menu=t(:submenu_stat_receive_and_call)
      @controller_name=t(:submenu_stat_receive_and_call)
      @script='stats/index_ad'
      receive_and_call      
    when 'app'
      template='admin/stats/app_and_banner'
      @sub_menu=t(:submenu_stat_app)
      @controller_name=t(:submenu_stat_app)
      @script='stats/index_ad'      
      app_and_banner
    when 'banner'
      template='admin/stats/app_and_banner'
      @sub_menu=t(:submenu_stat_banner)
      @controller_name=t(:submenu_stat_banner)
      @script='stats/index_ad'      
      app_and_banner
    end
    
    respond_to do |format|
      format.html { render :template => template }
      format.json { render :json => @stats }
      format.xls do
        response.headers['Content-Disposition'] = ActionDispatch::Http::ContentDisposition.format(disposition: 'attachment', filename: "stats-#{params[:type].presence || 'user'}-#{Time.zone.today}.xls")
        render :template => template, :layout => false
      end
    end
  end
  
  # GET /stats/1
  # GET /stats/1.json
  def show
    authorize! :read, Stat
    @ad = Ad.find(params[:id])
    @controller_name = t(:stats_ad_detail)

    logs = AdDailyStat.where(:ad_id => @ad.id)
    @ad_log_types = AdLogType.where(:id => logs.distinct.pluck(:ad_log_type_id)).order(:id).to_a
    period = period_sql('ad_daily_stats.date')
    select = ["#{period} AS period", 'SUM(ad_daily_stats.point_sum) AS point_total', *@ad_log_types.map { |type| log_type_count_sql(type) }].join(', ')
    @stats = logs.select(select).group(Arel.sql(period)).order(Arel.sql("#{period} DESC"))
                 .where(:date => (change_date(params[:start_date],false))..(change_date(params[:end_date])))
                 .page(params[:page]).per(20)

    respond_to do |format|
      format.html
      format.json { render :json => @stats }
    end
  end

  # GET /ad_log/new
  # GET /ad_log/new.json
  def new
    @ad_log = AdLog.new

    respond_to do |format|
      format.html # new.html.erb
      format.json { render :json => @ad_log }
    end
  end

  # GET /ad_log/1/edit
  def edit
    @ad_log = AdLog.find(params[:id])
  end

  # POST /ad_log
  # POST /ad_log.json
  def create
    @ad_log = AdLog.new(params[:ad_log_type])

    respond_to do |format|
      if @ad_log.save
        format.html { redirect_to @ad_log, :notice =>  @controller_name +t(:message_success_insert)}
        format.json { render :json => @ad_log, :status => :created, :location => @ad_log }
      else
        format.html { render :action => "new" }
        format.json { render :json => @ad_log.errors, :status => :unprocessable_entity }
      end
    end
  end

  # PUT /ad_log/1
  # PUT /ad_log/1.json
  def update
    @ad_log = AdLog.find(params[:id])

    respond_to do |format|
      if @ad_log.update_attributes(params[:ad_log_type])
        format.html { redirect_to @ad_log, :notice => @controller_name +t(:message_success_insert)}
        format.json { head :no_content }
      else
        format.html { render :action => "edit" }
        format.json { render :json => @ad_log.errors, :status => :unprocessable_entity }
      end
    end
  end

  # DELETE /ad_log/1
  # DELETE /ad_log/1.json
  def destroy
    @ad_log = AdLog.find(params[:id])
    @ad_log.destroy

    respond_to do |format|
      format.html { redirect_to ad_logs_url }
      format.json { head :no_content }
    end
  end
  
  private 
  
  
  def market
    # users 에 가입 마켓 컬럼이 없는 DB 에서는 집계할 값이 없으므로 빈 화면을 보여준다
    unless User.column_names.include?('market')
      @markets=[]
      @stats=User.none.page(params[:page]).per(params[:per_page])
      return
    end

    @markets = User.select('users.market AS title, COUNT(*) AS count').group(:market).order(Arel.sql('COUNT(*) DESC')).limit(10).to_a
    period = period_sql('users.created_at', true)
    select = ["#{period} AS period", 'COUNT(*) AS total_count']
    @markets.each_with_index do |market, index|
      condition = market.title.nil? ? 'users.market IS NULL' : "users.market = #{User.connection.quote(market.title)}"
      select << "SUM(CASE WHEN #{condition} THEN 1 ELSE 0 END) AS market_#{index}_count"
    end

    @stats = User.select(select.join(', ')).group(Arel.sql(period)).order(Arel.sql("#{period} DESC"))
                 .where(:created_at => (change_date(params[:start_date],false))..(change_date(params[:end_date])))
                 .page(params[:page]).per(params[:per_page])
  end

  def user
    period = period_sql('users.created_at', true)
    # 휴대폰 번호가 있는 회원을 인증회원으로 본다. 컬럼이 NOT NULL 이라 없으면 빈 문자열이다
    has_mobile = "COALESCE(TRIM(users.mobile_num), '') <> ''"
    select = "#{period} AS period, " \
             "SUM(CASE WHEN #{has_mobile} THEN 1 ELSE 0 END) AS count_auth, " \
             "SUM(CASE WHEN #{has_mobile} THEN 0 ELSE 1 END) AS count_no_auth"

    @stats = User.select(select).group(Arel.sql(period)).order(Arel.sql("#{period} DESC"))
                 .where(:created_at => (change_date(params[:start_date],false))..(change_date(params[:end_date])))
                 .page(params[:page]).per(params[:per_page])
  end

  # 기간으로 묶는 SQL. 일: 날짜, 주: 그 주 일요일 날짜, 월: 연-월
  # datetime 컬럼은 UTC 로 저장되므로 utc 를 주면 앱 시간대로 옮긴 뒤 나눈다
  def period_sql(column, utc = false)
    offset = utc ? Time.zone.utc_offset : 0
    if User.connection.adapter_name == 'SQLite'
      column = "datetime(#{column}, '#{offset} seconds')" if utc
      case params[:period]
      when 'month' then "strftime('%Y-%m', #{column})"
      when 'week' then "date(#{column}, '-' || strftime('%w', #{column}) || ' days')"
      else "date(#{column})"
      end
    else
      column = "DATE_ADD(#{column}, INTERVAL #{offset} SECOND)" if utc
      case params[:period]
      when 'month' then "DATE_FORMAT(#{column}, '%Y-%m')"
      when 'week' then "DATE_SUB(DATE(#{column}), INTERVAL DAYOFWEEK(#{column}) - 1 DAY)"
      else "DATE(#{column})"
      end
    end
  end

  def log_type_count_sql(type)
    "SUM(CASE WHEN ad_daily_stats.ad_log_type_id = #{type.id} THEN ad_daily_stats.log_count ELSE 0 END) AS ad_log_type_#{type.id}_count"
  end

  # 주소에 ad_type_id 가 없으면 화면 종류에 맞는 광고 유형을 쓴다
  def stat_ad_type_id
    prefix, default = AD_TYPES.fetch(params[:type])
    params[:ad_type_id].presence || AdType.where(:file_prefix => prefix).order(:id).pick(:id) || default
  end

  def receive_and_call
    unless(params[:ad_log_type_id].blank? && params[:ad_log_type_id].to_i.integer?)
      @ad_log_types=AdLogType.select('id,title').where(:id=>params[:ad_log_type_id]).order('id desc').page(0).per(10)
    else
      @ad_log_types=AdLogType.select('id,title').where(:id=>[3,4]).order('id desc').page(0).per(10)
    end
    
    group=period_sql('ad_daily_stats.date')
    select="SUM(ad_daily_stats.log_count) AS total_count, #{group} AS period"
    
    @ad_log_types.each_with_index do |ad_log_type,index|
      select+=", #{log_type_count_sql(ad_log_type)}"
    end
    
    @stats = AdDailyStat.select(select).joins(:ad).group(Arel.sql(group)).order(Arel.sql("#{group} DESC")).where('ads.ad_type_id'=>stat_ad_type_id).where(:date => (change_date(params[:start_date],false))..(change_date(params[:end_date]))).page(params[:page]).per(params[:per_page])
  end
  
  
  def app_and_banner
    ad_type_id=stat_ad_type_id
    @ad_options=Ad.where(:ad_type_id=>ad_type_id).order(:id).limit(AdminResource::OPTION_LIMIT+1)
    unless params[:ad_id].blank?
      @ads=Ad.select('id,title').where(:ad_type_id=>ad_type_id).where(:id=>params[:ad_id]).page(0).per(6)
    else
      @ads=Ad.select('id,title').where(:ad_type_id=>ad_type_id).page(0).per(6)
    end
    
    group=period_sql('ad_daily_stats.date')
    select="SUM(ad_daily_stats.log_count) AS total_count, #{group} AS period"
    
    @ads.each_with_index do |ad,index|
      select+=", SUM(CASE WHEN ad_daily_stats.ad_id = #{ad.id} THEN ad_daily_stats.log_count ELSE 0 END) AS ad_#{ad.id}_count"
    end
    
    if params[:ad_log_type_id].blank?
      @stats = AdDailyStat.joins(:ad).select(select).group(Arel.sql(group)).order(Arel.sql("#{group} DESC")).where('ads.ad_type_id'=>ad_type_id).where('ad_daily_stats.ad_log_type_id'=>8).where(:date => (change_date(params[:start_date],false))..(change_date(params[:end_date]))).page(params[:page]).per(params[:per_page])
    else 
      @stats = AdDailyStat.joins(:ad).select(select).group(Arel.sql(group)).order(Arel.sql("#{group} DESC")).where('ads.ad_type_id'=>ad_type_id).where('ad_daily_stats.ad_log_type_id'=>params[:ad_log_type_id]).where(:date => (change_date(params[:start_date],false))..(change_date(params[:end_date]))).page(params[:page]).per(params[:per_page])
    end
  end
end
