class CreateRequestTypes < ActiveRecord::Migration[7.1]
  def change
    create_table :request_types do |t|
      t.string :title, null: false, limit: 60
      t.boolean :flag, null: false, default: true
      t.timestamps
    end
  end
end
