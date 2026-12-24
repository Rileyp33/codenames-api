# Codenames API

Rails 8 JSON API and Action Cable server for the Codenames mobile app.

- `POST /api/v1/local_games` with `{ "codename": "tiger" }` deals a new game
- `GET /api/v1/local_games/:id?codename=tiger` returns the board
- `POST /api/v1/local_games/:id/next_game` moves the whole party to a new game once this one is over
- `POST /api/v1/local_games/:id/assassin_team` with `{ "team": "red" }` says who hit the assassin
- `POST /api/v1/local_games/:id/reset_score` clears the party's score

  These three also take the `codename`.
- `GameChannel` (`game_id`, `codename`): send `{ cell_id }` to flip a card, receive the full board
- `TimerChannel` (`timer_id`, `codename`): relays timer start and reset

## Run locally

    bundle install
    bin/rails db:prepare
    bin/rails server -p 3001
    bin/rails test
    node script/smoke.mjs http://localhost:3001

## Deploy

Heroku with a Postgres add-on. The release phase migrates and loads the word
list. Live updates use Postgres LISTEN/NOTIFY, so Redis is not needed.

## Web app access

The live web app's address is allowed by default in `lib/web_origins.rb`. Set `WEB_ORIGINS` to a comma-separated list to replace it.
