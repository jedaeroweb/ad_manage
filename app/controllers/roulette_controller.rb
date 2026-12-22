class RouletteController < ApplicationController
  allow_unauthenticated_access except: :create

  def index
    @slots = RoulettePlay.slots
    @cost = RoulettePlay.cost
    @background = RouletteBackground.where(flag: true).order(priority: :desc, id: :desc).first
    @plays = authenticated? ? RoulettePlay.where(user_id: Current.user.id).includes(roulette_setting: :translations, roulette_present: :translations).order(id: :desc).limit(10) : []
  end

  def create
    play = RoulettePlay.play!(Current.user, client_ip_number)
    setting = play.roulette_setting
    present = play.roulette_present.first
    # 연속꽝 보상은 판에 칸이 없으므로 꽝 칸에 멈춘다
    index = RoulettePlay.slots.index { |slot| slot&.id == setting&.id } || RoulettePlay.slots.size - 1

    render json: { index: index, win: setting.present?, title: helpers.roulette_result_title(play), amount: play.amount, balance: Current.user.point,
                   present: present && { title: present.title, photo: present.photo.large_thumb.url } }
  rescue User::NotEnoughPoint => e
    render json: { error: e.message }, status: :unprocessable_entity
  end
end
