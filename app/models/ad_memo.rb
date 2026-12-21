class AdMemo < ActiveRecord::Base
  # attr_accessible :ad_id, :content
  #validates_presence_of :content
  belongs_to :ad, :foreign_key => :id, :inverse_of => :ad_memo, :autosave=>true
  accepts_nested_attributes_for :ad, :allow_destroy => true
end
