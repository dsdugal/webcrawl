# frozen_string_literal: true

class InitialSchema < ActiveRecord::Migration[8.1]
  def change
    create_table :snapshots do |t|
      t.string :url, null: false
      t.string :content_sha256, null: false

      t.timestamps
    end
    add_index :snapshots, :url, unique: true
  end
end
