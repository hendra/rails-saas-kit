class CreateSubscriptionsAndBillingEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :subscriptions do |t|
      t.references :organization, null: false, foreign_key: true, index: { unique: true }
      t.string :plan_key, null: false, default: "free"
      t.string :status, null: false, default: "inactive"
      t.string :provider, null: false, default: "fake"
      t.string :provider_customer_id
      t.string :provider_subscription_id
      t.string :billing_interval, null: false, default: "monthly"
      t.datetime :trial_ends_at
      t.datetime :current_period_ends_at
      t.datetime :canceled_at
      t.datetime :ended_at
      t.timestamps
    end

    create_table :billing_events do |t|
      t.references :organization, foreign_key: true
      t.string :provider, null: false
      t.string :provider_event_id, null: false
      t.string :event_type, null: false
      t.jsonb :payload, null: false, default: {}
      t.datetime :processed_at
      t.string :status, null: false, default: "received"
      t.timestamps
    end
    add_index :billing_events, [ :provider, :provider_event_id ], unique: true

    create_table :usage_records do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :metric, null: false
      t.integer :quantity, null: false, default: 0
      t.string :period_key, null: false
      t.timestamps
    end
    add_index :usage_records, [ :organization_id, :metric, :period_key ], unique: true, name: "index_usage_records_on_org_metric_period"
  end
end
