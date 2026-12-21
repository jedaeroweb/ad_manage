class CreateRoleAdmins < ActiveRecord::Migration[7.1]
  def change
    create_table :role_admins do |t|
      t.references :role, null: false
      t.references :admin, null: false
    end
  end
end
