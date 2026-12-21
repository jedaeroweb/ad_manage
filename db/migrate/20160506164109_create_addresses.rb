class CreateAddresses < ActiveRecord::Migration[7.1]
  def change
    create_table :addresses do |t|
      t.references :parent_address, null: false, default: 0
      t.integer :level, null: false, default: 0
      t.string :name, null: false, limit: 60
      t.string :zipcode, limit: 10
      t.float :latitude, default: 0.0
      t.float :longitude, default: 0.0
      t.string :full_address, null: false, limit: 255
      t.boolean :flag, null: false, default: true
      t.timestamps
    end

    add_index :addresses, :name
  end
end
