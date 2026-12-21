class CreateGameTables < ActiveRecord::Migration[8.1]
  def change
    create_table :words do |t|
      t.string :word, null: false, index: { unique: true }
      t.timestamps
    end

    create_table :games do |t|
      t.string :codename, null: false
      t.string :result
      t.timestamps
    end

    create_table :cells do |t|
      t.references :game, null: false, foreign_key: true, index: false
      t.references :word, null: false, foreign_key: true
      t.string :color, null: false
      t.integer :position, null: false
      t.string :flipped_status, null: false, default: "down"
      t.timestamps
      t.index [:game_id, :position], unique: true
    end
  end
end
