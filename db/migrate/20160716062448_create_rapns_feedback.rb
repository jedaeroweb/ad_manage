class CreateRapnsFeedback < ActiveRecord::Migration[7.1]
  def change
    create_table :rapns_feedback do |t|
      t.string :device_token, null: false, limit: 64
      t.datetime :failed_at, null: false
      t.timestamps
    end

    add_index :rapns_feedback, :device_token
  end
end
