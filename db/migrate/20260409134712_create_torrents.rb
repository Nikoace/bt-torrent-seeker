class CreateTorrents < ActiveRecord::Migration[8.1]
  def change
    create_table :torrents do |t|
      t.references :anime, null: true, foreign_key: true
      t.string :title
      t.text :magnet_uri
      t.bigint :size_bytes
      t.integer :seeders
      t.integer :leechers
      t.datetime :published_at
      t.string :source_site
      t.string :source_url
      t.integer :episode_number
      t.string :sub_group
      t.string :resolution

      t.timestamps
    end
  end
end
