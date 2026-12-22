# IPv4 를 숫자로 저장하면 128.0.0.0 이상은 MySQL 의 4바이트 정수를 넘는다
class ChangeClientIpToBigint < ActiveRecord::Migration[8.1]
  TABLES = %i[user_login_logs roulette_plays].freeze

  def up
    TABLES.each { |table| change_column table, :client_ip, :bigint, null: false }
  end

  def down
    TABLES.each { |table| change_column table, :client_ip, :integer, null: false }
  end
end
