# Codenames API

Rails 8 JSON API and Action Cable server for the Codenames mobile app.

- `POST /api/v1/local_games` with `{ "codename": "tiger" }` deals a new game
- `GET /api/v1/local_games/:id?codename=tiger` returns the board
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

Set `WEB_ORIGINS` to the comma-separated addresses that may call the API from a browser.
