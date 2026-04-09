class CreateAnimes < ActiveRecord::Migration[8.1]
  def change
    create_table :animes do |t|
      t.integer :bangumi_id, null: false
      t.string :title
      t.string :title_cn
      t.string :cover_url
      t.integer :episode_count
      t.date :air_date
      t.integer :air_weekday
      t.text :summary
      t.decimal :rating
      t.integer :season_year
      t.integer :season_quarter

      t.timestamps
    end
    add_index :animes, :bangumi_id, unique: true
  end
end
