class CreateAuditEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :audit_events do |t|
      t.references :organization, foreign_key: true
      t.references :actor, foreign_key: { to_table: :users }
      t.string :action, null: false
      t.string :resource_type
      t.bigint :resource_id
      t.jsonb :metadata, null: false, default: {}
      t.string :ip_address
      t.string :request_id
      t.datetime :occurred_at, null: false
      t.timestamps
    end

    add_index :audit_events, [ :organization_id, :occurred_at ]
    add_index :audit_events, [ :resource_type, :resource_id ]
    add_index :audit_events, :action
  end
end
