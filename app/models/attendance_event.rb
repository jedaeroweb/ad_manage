class AttendanceEvent < ActiveRecord::Base
  include Translatable
  translates :title
  #  attr_accessible  :title, :flag
  validates_presence_of :title
  mount_uploader :photo, AttendanceUploader
end
