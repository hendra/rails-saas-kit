class CreateTasks < ActiveRecord::Migration[8.1]
  def change
    create_table :tasks do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :project, null: false, foreign_key: true
      t.references :assignee, foreign_key: { to_table: :users }
      t.string :title, null: false
      t.text :description
      t.string :status, null: false, default: "todo"
      t.date :due_on
      t.timestamps
    end

    add_index :tasks, [ :organization_id, :project_id ]
    add_index :tasks, [ :organization_id, :status ]
    add_foreign_key :tasks, :projects, column: [ :project_id, :organization_id ], primary_key: [ :id, :organization_id ]
  end
end
