class CreateIdempotencyAndWebhooks < ActiveRecord::Migration[8.1]
  def change
    create_table :idempotency_keys do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :key, null: false
      t.string :request_path, null: false
      t.string :request_method, null: false
      t.string :request_hash, null: false
      t.integer :response_status
      t.jsonb :response_body, null: false, default: {}
      t.datetime :locked_at
      t.timestamps
    end
    add_index :idempotency_keys, [ :organization_id, :key ], unique: true

    create_table :webhook_endpoints do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :url, null: false
      t.string :secret_digest, null: false
      t.string :events, null: false, default: "*"
      t.boolean :enabled, null: false, default: true
      t.timestamps
    end

    create_table :webhook_deliveries do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :webhook_endpoint, null: false, foreign_key: true
      t.string :event_type, null: false
      t.jsonb :payload, null: false, default: {}
      t.string :status, null: false, default: "pending"
      t.integer :attempts, null: false, default: 0
      t.datetime :delivered_at
      t.text :last_error
      t.timestamps
    end
  end
end
