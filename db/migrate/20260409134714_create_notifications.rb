class CreateNotifications < ActiveRecord::Migration[8.1]
  def change
    create_table :notifications do |t|
      t.references :subscription, null: false, foreign_key: true
      t.references :torrent, null: false, foreign_key: true
      t.string :message
      t.boolean :read, default: false, null: false

      t.timestamps
    end
  end
end
