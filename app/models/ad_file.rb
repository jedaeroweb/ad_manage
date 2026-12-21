class AdFile < ActiveRecord::Base
  #  attr_accessible :filetype, :filename, :fileext, :filesize, :checksum, :valid, :photo, :ad_id, :ad_file_type_id, :photo_cache, :flag
  validates_presence_of :ad_id
  belongs_to :ad, :autosave => true, :counter_cache => true
  belongs_to :ad_file_type, :autosave => true
  mount_uploader :photo, AdUploader
  validates_presence_of :photo, :on => :create
  before_validation :set_file_info, :if => :photo_changed?

  private

  # 파일 정보 컬럼은 올린 파일에서 채운다
  def set_file_info
    return if photo.blank? || photo.file.blank?

    self.filetype = photo.file.content_type.to_s
    self.fileext = photo.file.extension.to_s
    self.filesize = photo.file.size
    self.checksum = Digest::MD5.file(photo.file.path).hexdigest
  end
end
