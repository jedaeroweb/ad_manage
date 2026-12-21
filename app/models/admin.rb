class Admin < ActiveRecord::Base
  devise :database_authenticatable, :registerable, :trackable, :validatable, :timeoutable
  # attr_accessible :parent_id, :login_id, :nickname, :email, :password, :password_confirmation, :photo, :photo_cache, :flag, :address1, :address2, :tel1, :tel2, :company
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates_uniqueness_of :email
  validates_length_of :name, within: 1..60
  validates_length_of :email, within: 4..150
  validates_length_of :password, within: 5..255, allow_nil: true

  has_one :admin_picture, dependent: :destroy
  has_one :role_admin, dependent: :destroy
  has_one :role, through: :role_admin
  has_many :admin_login_log, dependent: :destroy
  accepts_nested_attributes_for :admin_picture, allow_destroy: true

  def role?(role)
    unless self.role.present?
      return false
    end

    if self.role.role==role.to_s
      return true
    else
      return false
    end
  end

  # 사용여부가 "중지"인 관리자는 로그인할 수 없고, 이미 로그인한 상태여도 다음 요청에서 끊긴다
  def active_for_authentication?
    super && enable?
  end

  def inactive_message
    enable? ? super : :disabled
  end

  def timeout_in
    1.day
  end
end
