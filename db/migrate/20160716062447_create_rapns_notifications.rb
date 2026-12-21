class CreateRapnsNotifications < ActiveRecord::Migration[7.1]
  def change
    create_table :rapns_notifications do |t|
      t.integer :badge
      t.string :device_token, null: false, limit: 64
      t.string :sound, default: "1.aiff"
      t.string :alert
      t.text :attributes_for_device
      t.integer :expiry, null: false, default: 1.day.to_i
      t.boolean :delivered, null: false, default: false
      t.datetime :delivered_at
      t.boolean :failed, null: false, default: false
      t.datetime :failed_at
      t.integer :error_code
      t.string :error_description
      t.datetime :deliver_after
      t.timestamps
    end

    add_index :rapns_notifications, [:delivered, :failed, :deliver_after], name: "index_rapns_notifications_multi"
  end
end
