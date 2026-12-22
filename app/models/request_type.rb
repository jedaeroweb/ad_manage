class RequestType < ActiveRecord::Base
  include Translatable
  translates :title
  #  attr_accessible :title, :flag
  validates_presence_of :title
end
