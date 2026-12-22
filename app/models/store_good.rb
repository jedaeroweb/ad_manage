class StoreGood < ActiveRecord::Base
  include Translatable
  translates :title, :description_short, :description
  # attr_accessible :store_type_id, :description_short, :description, :flag, :order_count, :proirity_flag, :hot_flag, :new_flag, :sale_end_time, :sale_price, :sale_start_time, :sale_type, :stock_count, :title
  validates_presence_of :description_short, :description, :sale_end_time, :sale_price, :sale_start_time, :sale_type, :title
#  validates :money, :numericality => { :only_integer => true }

  belongs_to :store_type
  has_many :store_good_picture
  has_many :store_order

  scope :on_sale, -> {
    where(:flag => true, :sale_type => 'point').where('sale_start_time <= :now AND sale_end_time >= :now', :now => Time.current)
  }

  def price
    sale_price.ceil
  end
end
