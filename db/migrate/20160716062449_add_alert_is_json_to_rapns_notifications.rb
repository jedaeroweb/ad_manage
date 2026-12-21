class AddAlertIsJsonToRapnsNotifications < ActiveRecord::Migration[7.1]
  def change
    add_column :rapns_notifications, :alert_is_json, :boolean, default: false
  end
end
