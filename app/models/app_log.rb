class AppLog < ActiveRecord::Base
  belongs_to :app_log_type, :optional => true
  belongs_to :user, :optional => true
  #  attr_accessible :log_value
end
