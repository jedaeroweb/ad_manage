class CreateRapnsApps < ActiveRecord::Migration[7.1]
  def change
    create_table :rapns_apps do |t|
      t.string :key, null: false
      t.string :environment, null: false
      t.text :certificate, null: false
      t.string :password
      t.integer :connections, null: false, default: 1
      t.timestamps
    end
  end
end
