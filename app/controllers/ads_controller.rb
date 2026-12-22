class AdsController < ApplicationController
  allow_unauthenticated_access except: :reward
  before_action :set_ad, only: %i[show reward]

  def index
    @ads = Ad.live.includes(:translations, :ad_state, :ad_file).order(priority: :desc, id: :desc).page(params[:page]).per(12)
    @viewed_ids = authenticated? ? AdLog.where(user_id: Current.user.id, ad_log_type_id: Ad::VIEW_LOG_TYPE_ID).distinct.pluck(:ad_id) : []
  end

  def show
  end

  def reward
    amount = @ad.reward_view!(Current.user)
    redirect_to ad_path(@ad), notice: t(:ad_rewarded, amount: amount)
  rescue Ad::RewardClosed => e
    redirect_to ad_path(@ad), alert: e.message
  end

  private

  def set_ad
    @ad = Ad.live.find(params[:id])
  end
end
