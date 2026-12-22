class NoticesController < ApplicationController
  allow_unauthenticated_access
  def index
    @notices = Notice.published.includes(:translations).order(id: :desc).page(params[:page]).per(10)
  end

  def show
    @notice = Notice.published.find(params[:id])
    Notice.update_counters(@notice.id, view_count: 1)
  end
end
