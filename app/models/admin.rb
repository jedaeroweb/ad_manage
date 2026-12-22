class Admin < ApplicationRecord
  include SignInTracking

  # Devise 를 쓰던 때 저장한 비밀번호는 bcrypt(비밀번호 + 이 값) 이다. 그 관리자가 다시 로그인하면 새 방식으로 바꿔 저장한다
  LEGACY_PEPPER = '6d138eac1aebdfca0b9c931a59f79ceec581e5d8ec39c9889c2e6140c78c3b7f7ebe0d40232374ea777453c321f0bc7b6130a9eb0e4c5c3900e3bb3992bdebb8'.freeze

  has_secure_password
  attr_accessor :current_password
  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :email, presence: true, uniqueness: true, length: { within: 4..150 }, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates_length_of :name, within: 1..60
  validates :password, length: { minimum: 6 }, allow_blank: true

  has_many :admin_sessions, dependent: :delete_all
  has_one :admin_picture, dependent: :destroy
  has_one :role_admin, dependent: :destroy
  has_one :role, through: :role_admin
  has_many :admin_login_log, dependent: :destroy
  accepts_nested_attributes_for :admin_picture, allow_destroy: true

  def role?(role)
    self.role.present? && self.role.role == role.to_s
  end

  # Admin.authenticate_by(email:, password:) 와 Admin#authenticate 가 쓴다. 예전 방식으로 저장된 비밀번호도 받아 준다
  def authenticate_password(password)
    super || (legacy_password?(password) && upgrade_password(password))
  end
  alias_method :authenticate, :authenticate_password

  private

  def legacy_password?(password)
    BCrypt::Password.new(password_digest).is_password?("#{password}#{LEGACY_PEPPER}")
  rescue BCrypt::Errors::InvalidHash
    false
  end

  def upgrade_password(password)
    cost = ActiveModel::SecurePassword.min_cost ? BCrypt::Engine::MIN_COST : BCrypt::Engine.cost
    update_column(:password_digest, BCrypt::Password.create(password, cost: cost))
    self
  end
end
