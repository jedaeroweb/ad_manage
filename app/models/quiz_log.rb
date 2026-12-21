class QuizLog < ActiveRecord::Base
  #  attr_accessible :quizzes_id, :quiz_answers_id, :users_id, :created_at
  belongs_to :quiz, :foreign_key => :quizzes_id, :optional => true
  belongs_to :quiz_answer, :foreign_key => :quiz_answers_id, :optional => true
  belongs_to :user, :foreign_key => :users_id, :optional => true
end
