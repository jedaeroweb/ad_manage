class AttendanceEventPrize < ActiveRecord::Base
  include Translatable
  translates :title
  #  attr_accessible  :title, :photo, :flag
  belongs_to :attendance_event
  mount_uploader :photo, AttendanceUploader  
end
