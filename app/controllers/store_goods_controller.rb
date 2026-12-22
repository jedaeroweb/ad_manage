class StoreGoodsController < ApplicationController
  allow_unauthenticated_access
  def index
    @goods = StoreGood.on_sale.includes(:translations, :store_good_picture).order(hot_flag: :desc, id: :desc).page(params[:page]).per(12)
  end

  def show
    @good = StoreGood.on_sale.find(params[:id])
    mobile = Current.user.mobile_num if authenticated?
    @order = StoreOrder.new(customer_tel: mobile, delivery_tel: mobile)
  end
end
