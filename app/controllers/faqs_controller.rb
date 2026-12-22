class FaqsController < ApplicationController
  allow_unauthenticated_access
  def index
    @faqs = Faq.published.includes(:translations, faq_content: :translations).order(:id)
  end
end
