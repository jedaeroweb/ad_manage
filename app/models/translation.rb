# 한 레코드의 한 항목(field)을 한 언어(locale)로 옮긴 값. 한국어(기본 언어)는 원래 컬럼에 있다 (Translatable)
class Translation < ApplicationRecord
  validates :record_type, :record_id, :field, :value, presence: true
  validates :locale, inclusion: { in: -> (_) { Translation.locales } }
  validates :field, uniqueness: { scope: %i[record_type record_id locale] }

  # 번역을 넣는 언어. 기본 언어(한국어)는 원래 컬럼을 쓴다
  def self.locales
    (I18n.available_locales - [I18n.default_locale]).map(&:to_s)
  end
end
