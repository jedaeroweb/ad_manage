class ChangeStoreOrderChangeStatusReference < ActiveRecord::Migration[7.1]
  def change
    remove_column :store_orders, :status, :integer, null: false, default: 0
    add_column :store_orders, :store_order_status_id, :integer, null: false, default: 1
  end
end
