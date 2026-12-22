class AdminSession < ApplicationRecord
  include LoginSession

  belongs_to :admin
end
