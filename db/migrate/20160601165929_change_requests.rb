class ChangeRequests < ActiveRecord::Migration[7.1]
  def change
    remove_column :requests, :account_owner, :string, null: false, default: '', limit: 100
    remove_column :banks, :memo, :string
    remove_column :banks, :bank_code, :string, null: false, default: '', limit: 10
  end
end
