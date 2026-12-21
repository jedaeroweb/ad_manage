class CreateUserReferrals < ActiveRecord::Migration[7.1]
  def change
    create_table :user_referrals do |t|
      t.references :user, null: false
      t.references :recommend_user, null: false
    end

    add_index :user_referrals, [:user_id, :recommend_user_id], unique: true
  end
end
