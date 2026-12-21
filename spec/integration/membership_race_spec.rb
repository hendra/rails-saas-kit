require "rails_helper"

RSpec.describe "Membership/invitation race safety", type: :integration do
  let(:password) { "Password123!" }

  def with_thread_connection
    ActiveRecord::Base.connection_pool.with_connection { yield }
  end

  it "prevents concurrent ownership transfers from producing multiple owners" do
    owner = create(:user, password: password, password_confirmation: password)
    admin1 = create(:user)
    admin2 = create(:user)
    org = create(:organization, plan_key: "free")
    owner_m = create(:membership, :owner, user: owner, organization: org)
    a1 = create(:membership, :admin, user: admin1, organization: org)
    a2 = create(:membership, :admin, user: admin2, organization: org)

    barrier = Concurrent::CyclicBarrier.new(2) rescue nil
    # Fallback barrier without concurrent-ruby dependency
    unless barrier
      ready = Queue.new
      go = Queue.new
      barrier = Object.new
      barrier.define_singleton_method(:wait) { ready << true; go.pop }
      barrier.define_singleton_method(:release) { 2.times { go << true } }
      # prime by waiting in threads; release after both ready
      # simpler: use Mutex/ConditionVariable
    end

    results = Queue.new
    mutex = Mutex.new
    cv = ConditionVariable.new
    ready_count = 0

    threads = [ a1, a2 ].map do |target|
      Thread.new do
        with_thread_connection do
          mutex.synchronize do
            ready_count += 1
            cv.broadcast
            cv.wait(mutex) until ready_count == 2
          end
          begin
            Membership.transaction do
              org.memberships.active.lock.where(id: [ owner_m.id, target.id ]).order(:id).to_a
              actor = org.memberships.active.lock.find_by!(id: owner_m.id, role: "owner")
              raise ActiveRecord::RecordInvalid.new(owner_m) unless actor
              target.update!(role: "owner")
              actor.update!(role: "admin")
            end
            results << :ok
          rescue StandardError
            results << :error
          end
        end
      end
    end

    threads.each(&:join)
    outcomes = Array.new(2) { results.pop }

    org.reload
    owner_count = org.memberships.active.where(role: "owner").count
    expect(owner_count).to eq(1)
    expect(outcomes).to include(:ok)
    # At least one must fail or be serialized such that only one owner remains.
    expect(org.memberships.active.where(role: "owner").pluck(:user_id)).to satisfy { |ids| ids.length == 1 }
  end

  it "blocks invitation acceptance when active member seats are already full" do
    owner = create(:user)
    org = create(:organization, plan_key: "free") # seat_limit 3
    create(:membership, :owner, user: owner, organization: org)
    # Fill remaining active seats (total 3)
    2.times { create(:membership, :member, user: create(:user), organization: org) }
    expect(org.active_members_count).to eq(3)
    expect(org.seat_limit).to eq(3)

    invitee = create(:user, email: "full@example.com")
    invitation, raw = Invitation.issue!(organization: org, invited_by: owner, email: invitee.email, role: "member")

    expect {
      expect { invitation.accept!(invitee) }.to raise_error(ActiveRecord::RecordInvalid)
    }.not_to change { org.memberships.active.count }

    expect(invitation.reload.accepted?).to be(false)
    expect(org.memberships.find_by(user: invitee)).to be_nil
  end

  it "allows accepting invitation when pending invite exists but active seats are available (pending is seat-neutral)" do
    owner = create(:user)
    org = create(:organization, plan_key: "free") # seat_limit 3
    create(:membership, :owner, user: owner, organization: org)
    create(:membership, :member, user: create(:user), organization: org)
    # one active seat left, but create a pending invitation (counts toward seat_count, not active_members_count)
    _pending_inv, _raw = Invitation.issue!(organization: org, invited_by: owner, email: "pending@example.com", role: "member")
    expect(org.active_members_count).to eq(2)
    expect(org.pending_invitations_count).to eq(1)

    invitee = create(:user, email: "acceptme@example.com")
    invitation, raw = Invitation.issue!(organization: org, invited_by: owner, email: invitee.email, role: "member")
    # accepting should be allowed because active_members_count < seat_limit (pending invite is not active)
    expect {
      invitation.accept!(invitee)
    }.to change { org.memberships.active.count }.by(1)
    expect(invitation.reload.accepted?).to be(true)
  end
end
