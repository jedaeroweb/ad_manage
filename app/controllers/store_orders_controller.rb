class StoreOrdersController < ApplicationController

  def index
    @orders = StoreOrder.where(user_id: Current.user.id).includes(store_good: :translations, store_order_status: :translations).order(id: :desc).page(params[:page]).per(10)
  end

  def create
    @good = StoreGood.on_sale.find(params[:store_good_id])
    @order = StoreOrder.new(order_params.merge(user: Current.user, store_good: @good))
    @order.delivery_note = '없음' if @order.delivery_note.blank?
    @order.place!
    redirect_to store_orders_path, notice: t(:order_placed)
  rescue ActiveRecord::RecordInvalid
    render 'store_goods/show', status: :unprocessable_entity
  rescue User::NotEnoughPoint, StoreOrder::SoldOut => e
    redirect_to store_good_path(@good), alert: e.message
  end

  private

  def order_params
    params.require(:store_order).permit(:customer_tel, :delivery_tel, :delivery_zipcode, :delivery_address_1, :delivery_address_2, :delivery_note)
  end
end
