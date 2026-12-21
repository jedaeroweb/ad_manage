class CreateStoreOrders < ActiveRecord::Migration[7.1]
  def change
    create_table :store_orders do |t|
      t.references :store_good
      t.references :user
      t.float :amount
      t.string :customer_tel, null: false, limit: 40
      t.string :delivery_tel, null: false, limit: 40
      t.string :delivery_zipcode, null: false, limit: 40
      t.string :delivery_address_1, null: false, limit: 40
      t.string :delivery_address_2, limit: 40
      t.string :delivery_note, limit: 200
      t.integer :status, null: false, default: 0
      t.string :shipping_method
      t.string :shipping_track_number
      t.datetime :shipping_time
      t.boolean :shipping_flag, default: false
      t.string :return_reason
      t.datetime :return_time
      t.boolean :return_flag, null: false, default: false
      t.text :note
      t.timestamps
    end
  end
end
