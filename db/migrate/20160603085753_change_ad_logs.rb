class ChangeAdLogs < ActiveRecord::Migration[7.1]
  def change
    add_column :ad_logs, :clientpoint, :integer
    add_column :ad_logs, :clienttime, :integer
  end
end
