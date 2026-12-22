# Rails 기본 인증(bin/rails g authentication)의 로그인 세션. 회원은 sessions, 관리자는 admin_sessions 를 쓴다.
# 앱이 회원을 DB 에서 바로 지워도 막히지 않도록 회원이 지워지면 세션도 함께 지워진다
class CreateSessions < ActiveRecord::Migration[8.1]
  def change
    create_table :sessions do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.string :ip_address
      t.string :user_agent

      t.timestamps
    end

    create_table :admin_sessions do |t|
      t.references :admin, null: false, foreign_key: { on_delete: :cascade }
      t.string :ip_address
      t.string :user_agent

      t.timestamps
    end
  end
end
