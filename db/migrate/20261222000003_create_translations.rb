# DB 내용의 다국어. 원래 컬럼(한국어)은 그대로 두고, 다른 언어 값만 여기에 담는다.
# 모바일 앱과 함께 쓰는 기존 테이블은 바꾸지 않는다
class CreateTranslations < ActiveRecord::Migration[8.1]
  def change
    create_table :translations do |t|
      t.string :record_type, null: false, limit: 60
      t.bigint :record_id, null: false
      t.string :field, null: false, limit: 40
      t.string :locale, null: false, limit: 10
      t.text :value, null: false

      t.timestamps
    end
    add_index :translations, %i[record_type record_id field locale], unique: true, name: 'index_translations_on_record_and_field_and_locale'
  end
end
