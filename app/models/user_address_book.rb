class UserAddressBook < ActiveRecord::Base
  # attr_accessible :user_id,:address_id, :name, :mobilephone, :address, :primary_flag
  validates_presence_of :user_id,:address_id, :name, :mobilephone, :address

  belongs_to :user, :autosave => true
  # address 는 상세 주소 문자열 컬럼이라 관계 이름을 다르게 둔다
  belongs_to :region, :class_name => 'Address', :foreign_key => :address_id, :optional => true
end
