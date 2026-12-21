class StoreOrder < ActiveRecord::Base
  #  attr_accessible :amount, :customer_tel, :delivery_name, :delivery_address_1, :delivery_address_2, :delivery_note, :delivery_tel, :delivery_zipcode, :return_flag, :return_reason, :return_time, :shipping_flag, :shipping_method, :shipping_time, :shipping_track_number, :store_order_status_id, :store_good_id, :user_id
  validates_presence_of :amount, :customer_tel, :delivery_address_1, :delivery_note, :delivery_tel, :delivery_zipcode, :store_order_status_id, :store_good_id, :user_id
  validates :amount, :numericality => { :only_float => true }
  belongs_to :user, :autosave => true
  belongs_to :store_good, :autosave => true
  belongs_to :store_order_status, :autosave => true

  validates_length_of :customer_tel, :delivery_tel, :delivery_zipcode, :delivery_address_1, :delivery_address_2, :maximum => 40
  validates_length_of :delivery_note, :maximum => 200

  class SoldOut < StandardError; end

  # 포인트 차감, 재고 차감, 주문 기록을 함께 처리한다. 하나라도 실패하면 모두 되돌린다
  def place!
    user.with_lock do
      store_good.lock!
      raise SoldOut, I18n.t(:good_sold_out) unless store_good.stock_count.positive? && StoreGood.on_sale.exists?(store_good.id)

      self.amount = store_good.price
      self.store_order_status_id = 1
      user.change_point!(PointType.shop_id, -store_good.price)
      save!
      store_good.update_columns(:stock_count => store_good.stock_count - 1, :order_count => store_good.order_count + 1)
    end
  end
end
