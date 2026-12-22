class FaqContent < ActiveRecord::Base
  include Translatable
  translates :content
  #  attr_accessible :id, :content
  validates_presence_of :content
  belongs_to :faq, :foreign_key => :id, :inverse_of => :faq_content, :autosave=>true
  accepts_nested_attributes_for :faq, :allow_destroy => true
end
