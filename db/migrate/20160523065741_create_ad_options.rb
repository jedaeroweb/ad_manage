class CreateAdOptions < ActiveRecord::Migration[7.1]
  def change
    create_table :ad_options do |t|
      t.references :ad, null: false
      t.boolean :web_flag, null: false, default: false
      t.string :web_addr, limit: 200
      t.string :web_comment, limit: 200
      t.boolean :callback_flag, null: false, default: false
      t.string :callback_number, limit: 50
      t.string :callback_comment, limit: 200
      t.text :html_data
      t.timestamps
    end
  end
end
