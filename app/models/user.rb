class User < ApplicationRecord
  include SignInTracking

  # 비밀번호는 모바일 앱과 같은 SHA1(salt) 방식으로 저장한다 (password=, valid_password?)
  attr_reader :password
  attr_accessor :password_confirmation, :current_password

  # 이메일은 앞뒤 공백을 빼고 소문자로 저장·검색한다
  normalizes :email, with: ->(email) { email.strip.downcase }

  validates_presence_of :email
  validates :email, uniqueness: true, format: { with: /\A[^@\s]+@[^@\s]+\z/ }, allow_blank: true, if: :will_save_change_to_email?
  validates_presence_of :password, if: :password_required?
  validates_length_of :password, :within => 6..128, :allow_blank => true
  validates_length_of :username, :within => 4..60, :allow_blank=>true
  validates_uniqueness_of :username #, :nickname, :email
  validates_presence_of :username # in Chian , :nation_num, :mobile_num  :nickname, :email, :device_id, :service_provider
  validates_confirmation_of :password
  has_one :user_target_address, :class_name=>'UserTargetAddress', :dependent=>:destroy
  has_one :user_referral, :dependent=>:destroy
  has_one :address, :through=> :user_target_address
  has_one :recommend_user, :through=> :user_referral
  has_one :device, :dependent=>:nullify
  has_many :user_target, :class_name=>'UserTarget', :dependent=>:destroy
  has_many :target, :through=> :user_target
  has_many :user_point, :class_name=>'Point', :dependent=>:destroy
  has_many :user_login_log, :dependent=>:destroy
  has_many :ad_user, :dependent=>:destroy
  has_many :sessions, :dependent=>:delete_all

  mount_uploader :photo, UserUploader

  # 비밀번호 재설정 링크. 비밀번호나 이메일이 바뀌거나 이용이 중지되면 이미 보낸 링크는 못 쓴다
  generates_token_for :password_reset, :expires_in => 30.minutes do
    [encrypted_password, email, flag]
  end

  # 처리 중인 현금전환 신청이 있어 탈퇴할 수 없을 때
  class WithdrawBlocked < StandardError
    def message
      I18n.t(:withdraw_blocked)
    end
  end

  # 잔액보다 많이 쓰려고 할 때
  class NotEnoughPoint < StandardError
    def message
      I18n.t(:point_not_enough)
    end
  end

  validates_uniqueness_of :nickname, :allow_blank => true
  validates_length_of :nickname, :maximum => 40, :allow_blank => true

  # 이메일로도 로그인하므로 아이디에는 @ 를 쓸 수 없다
  validates_format_of :username, :without => /@/, :on => :create, :message => :no_at_sign, :allow_blank => true
  # 회원이 마이페이지에서 고칠 때만 확인한다
  validates_presence_of :nickname, :mobile_num, :on => :profile
  validates_length_of :mobile_num, :maximum => 20, :on => :profile
  validates_length_of :email, :maximum => 100, :on => :profile

  # 아이디 칸에 아이디나 이메일을 넣을 수 있다
  def self.find_for_authentication(login)
    login = login.to_s.strip
    find_by(:username => login) || (find_by(:email => login) if login.include?('@'))
  end

  # 로그인. 아이디나 비밀번호가 틀리면 nil
  def self.authenticate_by(username:, password:)
    user = find_for_authentication(username)
    user if user&.valid_password?(password)
  end

  def valid_password?(password)
    encrypted_password.present? && ActiveSupport::SecurityUtils.secure_compare(User.encrypt(password.to_s, salt.to_s), encrypted_password)
  end

  # 포인트 기록과 잔액(users.point)을 함께 바꾼다. 쓰는 포인트는 음수
  def change_point!(point_type_id, amount)
    with_lock do
      raise NotEnoughPoint if (point + amount).negative?

      record = Point.create!(:user_id => id, :point_type_id => point_type_id, :amount => amount)
      update_column(:point, point + amount)
      record
    end
  end

  # 회원이 직접 탈퇴한다. 받을 돈이 남아 있으면 막는다
  def withdraw!
    with_lock do
      raise WithdrawBlocked if Request.pending.exists?(:user_id => id)

      archive_and_destroy!
    end
  end

  # 탈퇴회원에 남기고 지운다. 별명·이메일이 없는 회원도 처리할 수 있게 빈 값으로 남긴다
  def archive_and_destroy!
    transaction do
      values = %w[username nickname email nation_num mobile_num].index_with { |name| self[name].to_s }
      DeleteUser.new(values).save!(:validate => false)
      destroy!
    end
  end

  def password=(pass)
    @password=pass
    return if pass.blank? # 비어 있을 때는 저장된 비밀번호를 건드리지 않는다

    self.salt = SecureRandom.alphanumeric(10)
    self.encrypted_password = User.encrypt(@password, self.salt)
  end

  def self.encrypt(pass, salt)
    Digest::SHA1.hexdigest(pass+salt+'sleeping-lion')
  end

  private

  # 새 회원이거나 비밀번호를 바꿀 때만 비밀번호가 있어야 한다
  def password_required?
    new_record? || !password.nil? || !password_confirmation.nil?
  end
end
