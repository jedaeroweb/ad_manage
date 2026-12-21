class AdUser < ActiveRecord::Base
  # attr_accessible :ad_id, :user_id, :ad_log_type_id
  belongs_to :ad, :optional => true
  belongs_to :user, :optional => true
  belongs_to :ad_log_type, :optional => true
end
