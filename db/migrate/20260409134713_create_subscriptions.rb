class CreateSubscriptions < ActiveRecord::Migration[8.1]
  def change
    create_table :subscriptions do |t|
      t.references :anime, null: false, foreign_key: true
      t.string :keyword
      t.string :sub_group
      t.string :resolution
      t.boolean :active, default: true, null: false
      t.datetime :last_checked_at

      t.timestamps
    end
  end
end
