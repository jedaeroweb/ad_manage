class CashRequestsController < ApplicationController
  before_action :load_list

  def index
    @cash_request = Request.new
  end

  def create
    values = params.require(:request).permit(:request_setting_id, :bank_id, :account_number)
    @cash_request = Request.new(user: Current.user, request_type_id: 1, account_number: values[:account_number].to_s.strip.first(100),
                                request_setting: @settings.find_by(id: values[:request_setting_id]), bank: @banks.find_by(id: values[:bank_id]))
    if @cash_request.valid?
      @cash_request.submit!
      redirect_to cash_requests_path, notice: t(:cash_requested)
    else
      render :index, status: :unprocessable_entity
    end
  rescue User::NotEnoughPoint => e
    redirect_to cash_requests_path, alert: e.message
  end

  private

  def load_list
    @settings = RequestSetting.where(flag: true).includes(:translations).order(:amount)
    @banks = Bank.where(flag: true).includes(:translations).order(:id)
    @requests = Request.where(user_id: Current.user.id).includes(request_type: :translations, bank: :translations).order(id: :desc).page(params[:page]).per(10)
  end
end
