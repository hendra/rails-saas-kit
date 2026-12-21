class HardenBillingEventTenantNullability < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      DELETE FROM billing_events WHERE organization_id IS NULL
    SQL
    change_column_null :billing_events, :organization_id, false
  end

  def down
    change_column_null :billing_events, :organization_id, true
  end
end
