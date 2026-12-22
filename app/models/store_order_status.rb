class StoreOrderStatus < ActiveRecord::Base
  include Translatable
  translates :title
  # attr_accessible :flag, :title
  has_many :store_order
end