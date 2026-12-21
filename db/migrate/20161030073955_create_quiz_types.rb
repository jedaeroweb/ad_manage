class CreateQuizTypes < ActiveRecord::Migration[7.1]
  def change
    create_table :quiz_types do |t|
      t.string :title, limit: 100
      t.boolean :flag, null: false, default: true
      t.timestamps
    end
  end
end
