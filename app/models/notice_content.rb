class NoticeContent < ActiveRecord::Base
  include Translatable
  translates :content
  # attr_accessible :id, :content
  validates_presence_of :content
  belongs_to :notice, :foreign_key => :id, :inverse_of => :notice_content, :autosave=>true
  accepts_nested_attributes_for :notice, :allow_destroy => true
end
