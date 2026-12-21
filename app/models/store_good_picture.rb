class StoreGoodPicture < ActiveRecord::Base
  self.inheritance_column = nil # type 은 STI 가 아닌 일반 컬럼
  #  attr_accessible :filename, :flag, :store_good_id, :title, :photo, :photo_cache
  validates_presence_of :store_good_id, :title, :photo
  belongs_to :store_good, :autosave=>true, :counter_cache => true
  mount_uploader :photo, StoreUploader
  before_save { self.filename = photo.file.filename if photo_changed? && photo.file }
end
