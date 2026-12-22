class HomeController < ApplicationController
  allow_unauthenticated_access
  def index
    @ads = Ad.live.includes(:translations, :ad_state, :ad_file).order(priority: :desc, id: :desc).limit(4)
    @goods = StoreGood.on_sale.includes(:translations, :store_good_picture).order(hot_flag: :desc, id: :desc).limit(4)
    @notices = Notice.published.includes(:translations).order(id: :desc).limit(5)
  end
end
