class BillingsController < ApplicationController
  before_action :set_organization

  def show
    authorize @organization, :billing?
    @subscription = @organization.subscription || @organization.build_subscription(plan_key: @organization.plan_key, status: "inactive", provider: billing_adapter_name)
    @plans = PlanCatalog.all
  end

  def update
    authorize @organization, :billing?
    plan_key = params.require(:plan_key)
    result = Billing::Service.new(@organization).change_plan!(plan_key: plan_key, actor: current_user)
    redirect_to organization_billing_path(@organization), notice: "Plan updated to #{result.plan_key}."
  rescue Billing::Error => e
    redirect_to organization_billing_path(@organization), alert: e.message
  end

  def checkout
    authorize @organization, :billing?
    plan_key = params.require(:plan_key)
    result = Billing::Service.new(@organization).checkout!(plan_key: plan_key, actor: current_user, success_url: organization_billing_url(@organization), cancel_url: organization_billing_url(@organization))
    if result.redirect_url
      redirect_to result.redirect_url, allow_other_host: true
    else
      redirect_to organization_billing_path(@organization), notice: "Subscription activated."
    end
  rescue Billing::Error => e
    redirect_to organization_billing_path(@organization), alert: e.message
  end

  def portal
    authorize @organization, :billing?
    result = Billing::Service.new(@organization).portal!(return_url: organization_billing_url(@organization))
    if result.redirect_url
      redirect_to result.redirect_url, allow_other_host: true
    else
      redirect_to organization_billing_path(@organization), notice: "No billing portal for the fake adapter."
    end
  rescue Billing::Error => e
    redirect_to organization_billing_path(@organization), alert: e.message
  end

  def cancel
    authorize @organization, :billing?
    Billing::Service.new(@organization).cancel!(actor: current_user)
    redirect_to organization_billing_path(@organization), notice: "Subscription cancellation requested."
  rescue Billing::Error => e
    redirect_to organization_billing_path(@organization), alert: e.message
  end

  private

  def set_organization
    @organization = current_organization
  end

  def billing_adapter_name
    Rails.configuration.x.billing_adapter
  end
end
