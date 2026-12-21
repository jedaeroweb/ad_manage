class CreateQuizAnswers < ActiveRecord::Migration[7.1]
  def change
    create_table :quiz_answers do |t|
      t.references :quiz_questions
      t.string :title, null: false
      t.boolean :is_correct, null: false, default: false
      t.timestamps
    end
  end
end
