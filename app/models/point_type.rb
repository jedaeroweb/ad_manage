class PointType < ActiveRecord::Base
  include Translatable
  translates :title
  # 코드에서 쓰는 유형 번호 (db/seeds.rb)
  SIGN_UP = 1
  GAME_PLAY = 5
  GAME_WIN = 6
  CASH_REQUEST = 7
  AD_VIEW = 8

  # 예전 유형 목록에 없던 상점 구매용
  def self.shop_id
    find_or_create_by!(:title => '상품구매').id
  end

  #  attr_accessible :id, :title, :amount, :flag, :transact_type, :created_at
  validates_presence_of :title
  validates :amount, :numericality => { :only_integer => true }    
end
