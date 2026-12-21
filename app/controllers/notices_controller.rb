class NoticesController < ApplicationController
  def index
    @notices = Notice.published.order(id: :desc).page(params[:page]).per(10)
  end

  def show
    @notice = Notice.published.find(params[:id])
    Notice.update_counters(@notice.id, view_count: 1)
  end
end
