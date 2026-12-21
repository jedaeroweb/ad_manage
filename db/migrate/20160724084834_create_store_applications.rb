class CreateStoreApplications < ActiveRecord::Migration[7.1]
  def change
    create_table :store_applications do |t|
      t.references :store_good
      t.references :user
      t.timestamps
    end
  end
end
