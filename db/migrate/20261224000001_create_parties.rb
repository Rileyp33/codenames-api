class CreateParties < ActiveRecord::Migration[8.1]
  def change
    create_table :parties do |t|
      t.integer :red_wins, null: false, default: 0
      t.integer :blue_wins, null: false, default: 0
      t.integer :red_cups, null: false, default: 0
      t.integer :blue_cups, null: false, default: 0
      t.timestamps
    end

    add_reference :games, :party, foreign_key: true
    # The team that hit the assassin, once a player says which.
    add_column :games, :assassin_team, :string
  end
end
