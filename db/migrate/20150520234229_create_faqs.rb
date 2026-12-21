class CreateFaqs < ActiveRecord::Migration[7.1]
  def change
    create_table :faqs do |t|
      t.string :title, null: false, limit: 60
      t.integer :view_count, default: 0
      t.boolean :flag, null: false, default: true
      t.timestamps
    end

    create_table :faq_contents do |t|
      t.boolean :html, null: false, default: false
      t.text :content, null: false
    end
  end
end
