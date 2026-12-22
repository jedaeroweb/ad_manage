# DB 내용의 다국어.
#
#   class Notice < ApplicationRecord
#     include Translatable
#     translates :title
#   end
#
#   notice.title                                     # 지금 언어(I18n.locale)의 번역, 없으면 원래 컬럼(한국어)
#   notice.translate(:title, en: 'Hi', ja: 'やあ')    # 번역 저장
#
# 목록에서는 includes(:translations) 로 번역을 함께 읽는다
module Translatable
  extend ActiveSupport::Concern

  included do
    has_many :translations, as: :record, dependent: :delete_all
    class_attribute :translated_fields, default: []
  end

  class_methods do
    def translates(*fields)
      self.translated_fields += fields.map(&:to_s)
      fields.each do |field|
        define_method(field) { translation_for(field) || super() }
      end
    end
  end

  def translation_for(field, locale = I18n.locale)
    return if locale.to_s == I18n.default_locale.to_s

    translations.find { |item| item.field == field.to_s && item.locale == locale.to_s }&.value.presence
  end

  # 언어별 값을 저장한다. 이미 있는 번역은 replace: true 일 때만 바꾼다
  def translate(field, replace: false, **values)
    values.each do |locale, value|
      item = translations.find_or_initialize_by(field: field.to_s, locale: locale.to_s)
      next if item.persisted? && !replace

      item.update!(value: value)
    end
    self
  end
end
