class InvitationMailer < ApplicationMailer
  def invite
    @invitation = params[:invitation]
    @raw_token = params[:raw_token]
    @organization = @invitation.organization
    mail to: @invitation.email, subject: "You're invited to join #{@organization.name}"
  end
end
