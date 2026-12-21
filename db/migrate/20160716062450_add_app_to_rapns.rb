class AddAppToRapns < ActiveRecord::Migration[7.1]
  def change
    add_column :rapns_notifications, :app, :string
    add_column :rapns_feedback, :app, :string
  end
end
