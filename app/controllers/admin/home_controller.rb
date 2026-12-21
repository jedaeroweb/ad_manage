class Admin::HomeController < Admin::AdminController
  RECENT = 5

  # 관리자 홈: 볼 권한이 있는 항목만 요약한다
  def index
    today = Time.zone.today.all_day
    month = (Time.zone.today.beginning_of_month.beginning_of_day..)

    if can?(:read, User)
      @user_stats = { total: User.count, today: User.where(created_at: today).count, month: User.where(created_at: month).count }
      @recent_users = User.order(id: :desc).limit(RECENT)
    end

    if can?(:read, Ad)
      @ad_stats = { active: Ad.where(flag: true).count, total: Ad.count }
    end

    if can?(:read, Request)
      @request_stats = { pending: Request.pending.count, pending_amount: Request.pending.sum(:amount) }
      @recent_requests = Request.includes(:user, :request_type).order(id: :desc).limit(RECENT)
    end

    if can?(:read, StoreOrder)
      orders = StoreOrder.where(created_at: month)
      @order_stats = { month: orders.count, waiting: StoreOrder.where(shipping_flag: false).count }
      @recent_orders = StoreOrder.includes(:user, :store_good, :store_order_status).order(id: :desc).limit(RECENT)
    end
  end

  def no_auth
  end
end
