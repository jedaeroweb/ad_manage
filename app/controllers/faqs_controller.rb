class FaqsController < ApplicationController
  def index
    @faqs = Faq.published.includes(:faq_content).order(:id)
  end
end
