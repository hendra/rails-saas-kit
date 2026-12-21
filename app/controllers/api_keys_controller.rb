class ApiKeysController < ApplicationController
  def index
    authorize ApiKey
    @api_keys = policy_scope(ApiKey).order(created_at: :desc)
    @api_key = current_organization.api_keys.new
  end

  def create
    @api_key = current_organization.api_keys.new(api_key_params)
    @api_key.created_by = current_user
    authorize @api_key

    raw = "rsk_#{SecureRandom.urlsafe_base64(32)}"
    @api_key.token_prefix = raw[0, 12]
    @api_key.token_digest = Digest::SHA256.hexdigest(raw)

    if @api_key.save
      AuditEvent.record!(action: "api_key.created", resource: @api_key, metadata: { name: @api_key.name, scopes: @api_key.scopes })
      flash[:notice] = "API key created. Copy it now: #{raw}"
      redirect_to organization_api_keys_path(current_organization)
    else
      @api_keys = policy_scope(ApiKey).order(created_at: :desc)
      render :index, status: :unprocessable_content
    end
  end

  def destroy
    @api_key = policy_scope(ApiKey).find(params[:id])
    authorize @api_key
    @api_key.revoke!
    AuditEvent.record!(action: "api_key.revoked", resource: @api_key, metadata: { name: @api_key.name })
    redirect_to organization_api_keys_path(current_organization), notice: "API key revoked."
  end

  private

  def api_key_params
    params.require(:api_key).permit(:name, :scopes, :expires_at)
  end
end
