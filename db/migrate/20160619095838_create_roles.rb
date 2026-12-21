class CreateRoles < ActiveRecord::Migration[7.1]
  def change
    create_table :roles do |t|
      t.string :title, null: false, limit: 60
      t.string :role, null: false, limit: 60
      t.boolean :enable, null: false, default: true
      t.timestamps
    end
  end
end
