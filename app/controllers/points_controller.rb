class PointsController < ApplicationController

  def index
    @points = Point.where(user_id: Current.user.id).includes(point_type: :translations).order(id: :desc).page(params[:page]).per(20)
  end
end
