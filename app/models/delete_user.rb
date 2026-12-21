class DeleteUser < ActiveRecord::Base
  # attr_accessible  :id, :username, :nickname, :email, :mobile_num, :nation_num
  # 탈퇴한 적이 있는 이메일이나 휴대폰 번호인지. 번호는 하이픈과 띄어쓰기를 무시하고 비교한다.
  # 아이디는 탈퇴 뒤 다른 사람이 쓸 수 있어서 보지 않는다
  def self.left_before?(user)
    email = user.email.to_s.strip.downcase
    mobile = user.mobile_num.to_s.delete('- ')
    (email.present? && exists?(['LOWER(email) = ?', email])) ||
      (mobile.present? && exists?(["REPLACE(REPLACE(mobile_num, '-', ''), ' ', '') = ?", mobile]))
  end

  validates_presence_of :username, :nickname, :email, :mobile_num, :nation_num 
end