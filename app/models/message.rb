class Message < ActiveRecord::Base
  self.table_name='sms_messages'
  belongs_to :user, :optional => true
end