class StoreApplication < ApplicationRecord
  belongs_to :store_good, counter_cache: true
  belongs_to :user
end
