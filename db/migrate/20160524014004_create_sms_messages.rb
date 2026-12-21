class CreateSmsMessages < ActiveRecord::Migration[7.1]
  def change
    create_table :sms_messages do |t|
      t.integer :msg_status, null: false, default: 0
      t.string :msg_phone, null: false, limit: 30
      t.string :msg_callback, null: false, limit: 30
      t.string :msg_charset, null: false, limit: 10
      t.string :msg_text, null: false, limit: 1000
      t.datetime :msg_sendtime
      t.datetime :msg_rslttime
      t.datetime :msg_lasttime
      t.integer :msg_rsltcode
      t.integer :msg_priority, null: false, default: 0
      t.string :msg_device_id
      t.references :user
      t.timestamps
    end
  end
end
