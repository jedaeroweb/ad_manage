class Ad < ActiveRecord::Base
  include Translatable
  translates :title, :description
  # attr_accessible :title, :ad_type_id, :sponsor_id, :agent_id, :priority, :show, :description, :memo, :flag, :display_type, :ad_memo_attributes, :ad_state_attributes, :ad_option_attributes, :ad_schedule_attributes
  validates_presence_of :title, :ad_type_id, :sponsor_id, :agent_id
  belongs_to :ad_type, :autosave=>true
  belongs_to :admin, :optional => true
  belongs_to :agent, :class_name => "Admin"
  belongs_to :sponsor, :autosave=>true, :counter_cache => true
  has_one :ad_state, :dependent=>:destroy
  has_one :ad_option, :dependent=>:destroy
  has_one :ad_memo, :foreign_key => :id, :inverse_of => :ad, :dependent=>:destroy 
  has_many :ad_file, :dependent=>:destroy
  has_many :ad_schedule, :dependent=>:destroy
  has_many :ad_target, :through => :ad_schedule
  has_many :ad_target_address, :through => :ad_schedule
  has_many :ad_target_cid, :through => :ad_schedule
  has_many :points_ad, :dependent=>:destroy
  has_many :point, :through => :points_ad
  accepts_nested_attributes_for :ad_memo, :allow_destroy => true
  accepts_nested_attributes_for :ad_state, :allow_destroy => true
  accepts_nested_attributes_for :ad_option, :allow_destroy => true
  accepts_nested_attributes_for :ad_schedule, :allow_destroy => true

  VIEW_LOG_TYPE_ID = 2 # 광고 기록 유형 "클릭"

  class RewardClosed < StandardError; end

  scope :live, -> { where(:flag => true, :id => AdSchedule.running.select(:ad_id)) }

  def view_reward
    ad_state ? ad_state.view_reward : 0
  end

  def viewed_by?(user)
    AdLog.exists?(:ad_id => id, :user_id => user.id, :ad_log_type_id => VIEW_LOG_TYPE_ID)
  end

  # 광고를 본 회원에게 한 번만 포인트를 준다. 목표수량(전체·일간)이 차면 주지 않는다. 0 은 제한 없음
  def reward_view!(user)
    user.with_lock do
      raise RewardClosed, I18n.t(:ad_already_viewed) if viewed_by?(user)
      raise RewardClosed, I18n.t(:ad_closed) if view_reward.zero?

      ad_state.lock!
      today = AdLog.where(:ad_id => id, :ad_log_type_id => VIEW_LOG_TYPE_ID, :created_at => Time.current.all_day).count
      if (ad_state.view_target.positive? && ad_state.view_total >= ad_state.view_target) ||
         (ad_state.view_daylimit.positive? && today >= ad_state.view_daylimit)
        raise RewardClosed, I18n.t(:ad_closed)
      end

      AdLog.create!(:ad_id => id, :user_id => user.id, :ad_log_type_id => VIEW_LOG_TYPE_ID, :point => view_reward)
      point = user.change_point!(PointType::AD_VIEW, view_reward)
      PointsAd.create!(:point => point, :ad => self)
      ad_state.update_columns(:view_total => ad_state.view_total + 1, :view_today => today + 1)
    end
    view_reward
  end
end
