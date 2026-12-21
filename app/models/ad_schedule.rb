class AdSchedule < ActiveRecord::Base
  # attr_accessible :ad_id, :title, :start_time, :end_time, :flag, :cpi_only_flag, :start_hour, :end_hour, :expire_time, :weekday0, :weekday1, :weekday2, :weekday3, :weekday4, :weekday5, :weekday6
  validates_presence_of :ad_id, :start_time, :end_time, :expire_time
  belongs_to :ad, :autosave=>true, :counter_cache => true
  has_many :ad_target, :dependent=>:destroy
  has_many :ad_target_address, :dependent=>:destroy, :class_name => "AdTargetAddress"
  has_many :ad_target_cid, :dependent=>:destroy
  accepts_nested_attributes_for :ad_target, :allow_destroy => true
  accepts_nested_attributes_for :ad_target_address, :allow_destroy => true
  accepts_nested_attributes_for :ad_target_cid, :allow_destroy => true

  # 지금 집행 중인 일정. weekday0 이 일요일이고, 종료 시간은 그 시각대까지 포함한다
  scope :running, -> {
    now = Time.current
    where(:flag => true, "weekday#{now.wday}" => true)
      .where('start_time <= :now AND end_time >= :now', :now => now)
      .where('(start_hour IS NULL OR start_hour <= :hour) AND (end_hour IS NULL OR end_hour >= :hour)', :hour => now.hour)
  }
end
