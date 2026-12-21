class HomeController < ApplicationController
  def index
    @ads = Ad.live.includes(:ad_state, :ad_file).order(priority: :desc, id: :desc).limit(4)
    @goods = StoreGood.on_sale.includes(:store_good_picture).order(hot_flag: :desc, id: :desc).limit(4)
    @notices = Notice.published.order(id: :desc).limit(5)
  end
end
