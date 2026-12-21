class CreateOrganizations < ActiveRecord::Migration[8.1]
  def change
    create_table :organizations do |t|
      t.string :name, null: false
      t.string :slug, null: false
      t.string :plan_key, null: false, default: "free"
      t.string :subscription_status, null: false, default: "inactive"
      t.string :billing_customer_id
      t.string :billing_subscription_id
      t.datetime :trial_ends_at
      t.datetime :current_period_ends_at
      t.integer :seat_limit, null: false, default: 3
      t.integer :project_limit, null: false, default: 5
      t.bigint :storage_limit_bytes, null: false, default: 104857600
      t.integer :api_request_limit, null: false, default: 10000
      t.string :status, null: false, default: "active"
      t.jsonb :settings, null: false, default: {}
      t.timestamps
    end

    add_index :organizations, :slug, unique: true
    add_index :organizations, :billing_customer_id
    add_index :organizations, :billing_subscription_id
  end
end
