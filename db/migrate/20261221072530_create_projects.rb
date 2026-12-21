class CreateProjects < ActiveRecord::Migration[8.1]
  def change
    create_table :projects do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :created_by, null: false, foreign_key: { to_table: :users }
      t.string :name, null: false
      t.text :description
      t.string :status, null: false, default: "active"
      t.timestamps
    end

    add_index :projects, [ :organization_id, :name ], unique: true
    add_index :projects, [ :id, :organization_id ], unique: true
  end
end
