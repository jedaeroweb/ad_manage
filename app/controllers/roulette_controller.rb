class RouletteController < ApplicationController
  before_action :authenticate_user!, only: :create

  def index
    @slots = RoulettePlay.slots
    @cost = RoulettePlay.cost
    @background = RouletteBackground.where(flag: true).order(priority: :desc, id: :desc).first
    @plays = user_signed_in? ? RoulettePlay.where(user_id: current_user.id).includes(:roulette_setting, :roulette_present).order(id: :desc).limit(10) : []
  end

  def create
    play = RoulettePlay.play!(current_user, client_ip_number)
    setting = play.roulette_setting
    present = play.roulette_present.first
    # 연속꽝 보상은 판에 칸이 없으므로 꽝 칸에 멈춘다
    index = RoulettePlay.slots.index { |slot| slot&.id == setting&.id } || RoulettePlay.slots.size - 1

    render json: { index: index, win: setting.present?, title: helpers.roulette_result_title(play), amount: play.amount, balance: current_user.point,
                   present: present && { title: helpers.db_text(present.title), photo: present.photo.large_thumb.url } }
  rescue User::NotEnoughPoint => e
    render json: { error: e.message }, status: :unprocessable_entity
  end
end
