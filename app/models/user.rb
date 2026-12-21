class User < ActiveRecord::Base
  devise :database_authenticatable, :registerable, :trackable, :validatable, :timeoutable, :authentication_keys => [:username]
  #  attr_accessible :id, :username, :nickname, :email, :password, :password_confirmation, :encrypted_password, :salt, :nation_num, :mobile_num, :device_id, :point, :coupon, :service_provider, :client_version, :flag, :photo, :photo_cache, :user_point_counter_attributes, :user_referral_attributes, :user_target_address_attributes
  # in China validates_format_of :email, :with => /^([^@\s]+)@((?:[-a-z0-9]+\.)+[a-z]{2,})$/i, :message => "Invalid email"
  validates_length_of :username, :within => 4..60, :allow_blank=>true
  validates_length_of :password, :within => 4..255, :allow_blank=>true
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
  def self.find_for_database_authentication(conditions)
    login = conditions[:username].to_s.strip
    find_by(:username => login) || (find_by(:email => login.downcase) if login.include?('@'))
  end

  # 비밀번호는 bcrypt 가 아니라 앱과 같은 SHA1(salt) 방식으로 저장되어 있다
  def valid_password?(password)
    encrypted_password.present? && Devise.secure_compare(User.encrypt(password.to_s, salt), encrypted_password)
  end

  # 사용여부가 "중지"인 회원은 로그인할 수 없다
  def active_for_authentication?
    super && flag?
  end

  def inactive_message
    flag? ? super : :disabled
  end

  def timeout_in
    1.day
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
    return if pass.blank? # 로그인 화면처럼 비어 있을 때는 저장된 비밀번호를 건드리지 않는다

    self.salt = User.random_string(10)
    self.encrypted_password = User.encrypt(@password, self.salt)
  end

  def self.random_string(len)
    #generate a random password consisting of strings and digits
    chars = ("a".."z").to_a + ("A".."Z").to_a + ("0".."9").to_a
    newpass = ""
    1.upto(len) { |i| newpass << chars[rand(chars.size-1)] }
    return newpass
  end

  protected

  def self.encrypt(pass, salt)
    require 'digest/sha1'
    Digest::SHA1.hexdigest(pass+salt+'sleeping-lion')
  end
end
