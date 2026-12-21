class PagesController < ApplicationController
  skip_before_action :authenticate_user!
  skip_before_action :require_organization!
  skip_after_action :verify_authorized

  def home
  end
end
