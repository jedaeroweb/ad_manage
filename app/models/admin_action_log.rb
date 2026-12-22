class AdminActionLog < ApplicationRecord
  belongs_to :admin, optional: true
end
