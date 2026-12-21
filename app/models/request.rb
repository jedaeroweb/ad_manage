class Request < ActiveRecord::Base
  # attr_accessible :user_id, :request_setting_id, :request_type_id, :bank_id, :amount, :account_number # in China , :account_owner
  validates_presence_of  :user_id, :request_type_id, :bank_id, :amount, :account_number # in China, :account_owner
  validates :user_id, :numericality => { :only_integer => true }  
  validates :amount, :numericality => { :only_integer => true }
  # 처리완료(2)가 아닌 신청
  scope :pending, -> { where.not(:request_type_id => 2) }
  belongs_to :user, :autosave=>true
  belongs_to :point, :autosave=>true, :optional => true
  belongs_to :bank, :autosave=>true
  belongs_to :request_type, :autosave=>true
  belongs_to :request_setting, :autosave=>true

  # 신청 금액만큼 포인트를 차감하고 신청을 남긴다. 회원 화면과 관리자 화면이 함께 쓴다
  def submit!
    self.amount = request_setting.amount
    transaction do
      self.point = user.change_point!(PointType::CASH_REQUEST, -amount)
      save!
    end
  end
end
