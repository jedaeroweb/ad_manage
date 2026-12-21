class Role < ApplicationRecord
  validates_presence_of :title
  has_many :role_admins, dependent: :destroy
  has_many :admins, through: :role_admins
end
