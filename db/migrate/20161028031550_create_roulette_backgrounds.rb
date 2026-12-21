class CreateRouletteBackgrounds < ActiveRecord::Migration[7.1]
  def change
    create_table :roulette_backgrounds do |t|
      t.string :title, limit: 60
      t.string :photo, null: false
      t.boolean :priority, null: false, default: false
      t.boolean :flag, null: false, default: true
      t.timestamps
    end
  end
end
