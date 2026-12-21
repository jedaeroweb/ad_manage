class UserLoginLog < ActiveRecord::Base
  belongs_to :user, :optional => true
  # attr_accessible :client_ip, :created_at, :device_id, :flag
end