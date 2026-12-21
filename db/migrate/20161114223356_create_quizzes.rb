class CreateQuizzes < ActiveRecord::Migration[7.1]
  def change
    create_table :quizzes do |t|
      t.references :quiz_type, null: false
      t.string :title, limit: 100
      t.string :description
      t.string :photo
      t.integer :point, default: 1
      t.datetime :start_time
      t.datetime :end_time
      t.timestamps
    end
  end
end
