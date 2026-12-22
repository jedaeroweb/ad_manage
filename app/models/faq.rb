class Faq < ActiveRecord::Base
  include Translatable
  translates :title
  # attr_accessible :id, :title, :flag, :faq_content_attributes
  # 공개 화면에는 사용여부가 "사용"인 글만 보인다
  scope :published, -> { where(flag: true) }

  validates_presence_of :title
  has_one :faq_content, :foreign_key => :id, :inverse_of => :faq, :dependent=>:destroy
  accepts_nested_attributes_for :faq_content, :allow_destroy => true  
end
