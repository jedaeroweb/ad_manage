class Admin::AdminController < ApplicationController
  allow_unauthenticated_access
  before_action :require_admin_authentication
  load_and_authorize_resource

  rescue_from CanCan::AccessDenied do |_exception|
    render file: Rails.root.join('public/403.html'), status: :forbidden, layout: false
  end

  def layout
    if params[:no_layout]
      false
    elsif params[:popup]
      'admin/popup'
    else
      'admin/application'
    end
  end
end
