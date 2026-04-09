# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_04_09_134714) do
  create_table "animes", force: :cascade do |t|
    t.date "air_date"
    t.integer "air_weekday"
    t.integer "bangumi_id", null: false
    t.string "cover_url"
    t.datetime "created_at", null: false
    t.integer "episode_count"
    t.decimal "rating"
    t.integer "season_quarter"
    t.integer "season_year"
    t.text "summary"
    t.string "title"
    t.string "title_cn"
    t.datetime "updated_at", null: false
    t.index ["bangumi_id"], name: "index_animes_on_bangumi_id", unique: true
  end

  create_table "notifications", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "message"
    t.boolean "read", default: false, null: false
    t.integer "subscription_id", null: false
    t.integer "torrent_id", null: false
    t.datetime "updated_at", null: false
    t.index ["subscription_id"], name: "index_notifications_on_subscription_id"
    t.index ["torrent_id"], name: "index_notifications_on_torrent_id"
  end

  create_table "subscriptions", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.integer "anime_id", null: false
    t.datetime "created_at", null: false
    t.string "keyword"
    t.datetime "last_checked_at"
    t.string "resolution"
    t.string "sub_group"
    t.datetime "updated_at", null: false
    t.index ["anime_id"], name: "index_subscriptions_on_anime_id"
  end

  create_table "torrents", force: :cascade do |t|
    t.integer "anime_id"
    t.datetime "created_at", null: false
    t.integer "episode_number"
    t.integer "leechers"
    t.text "magnet_uri"
    t.datetime "published_at"
    t.string "resolution"
    t.integer "seeders"
    t.bigint "size_bytes"
    t.string "source_site"
    t.string "source_url"
    t.string "sub_group"
    t.string "title"
    t.datetime "updated_at", null: false
    t.index ["anime_id"], name: "index_torrents_on_anime_id"
  end

  add_foreign_key "notifications", "subscriptions"
  add_foreign_key "notifications", "torrents"
  add_foreign_key "subscriptions", "animes"
  add_foreign_key "torrents", "animes"
end
