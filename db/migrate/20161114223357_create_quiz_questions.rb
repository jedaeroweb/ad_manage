class CreateQuizQuestions < ActiveRecord::Migration[7.1]
  def change
    create_table :quiz_questions do |t|
      t.references :quizzes
      t.string :title, null: false
      t.timestamps
    end
  end
end
