# frozen_string_literal: true

# INTENTIONALLY UNSAFE FIXTURE - used only by TenantGuard negative tests.
# This file must never be loaded by the application.
class UnsafeProjectsController < ApplicationController
  def index
    @projects = Project.all
    render json: @projects
  end

  def show
    @project = Project.find(params[:id])
    render json: @project
  end
end
