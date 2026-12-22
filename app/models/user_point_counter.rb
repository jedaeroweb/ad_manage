# 회원별 포인트 집계. users 와 id 를 공유한다
class UserPointCounter < ApplicationRecord
  belongs_to :user, foreign_key: :id
end
