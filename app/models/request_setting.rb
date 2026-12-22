class RequestSetting < ActiveRecord::Base
  include Translatable
  translates :title
  #  attr_accessible :id, :title, :amount, :flag
  validates_presence_of :title, :amount
  validates :amount, :numericality => { :only_integer => true }
end
