// Plays complete two-player games against a running server.
// Usage: node script/smoke.mjs https://your-app.herokuapp.com   (Node 22+)
const base = (process.argv[2] || 'http://localhost:3001').replace(/\/$/, '')
const api = `${base}/api/v1/local_games`
const assert = (ok, message) => {
  if (!ok) throw new Error(`FAILED: ${message}`)
  console.log(`ok  ${message}`)
}

const player = (channels) => new Promise((resolve, reject) => {
  const socket = new WebSocket(base.replace(/^http/, 'ws') + '/cable', ['actioncable-v1-json'])
  const inbox = []
  const waiting = []
  let confirmed = 0
  const timeout = setTimeout(() => reject(new Error('cable connection timed out')), 15000)
  const client = {
    send: (id, data) => socket.send(JSON.stringify({ command: 'message', identifier: JSON.stringify(id), data: JSON.stringify(data) })),
    next: () => inbox.length ? Promise.resolve(inbox.shift()) : new Promise((done, fail) => {
      const timer = setTimeout(() => fail(new Error('no broadcast within 10s')), 10000)
      waiting.push((message) => { clearTimeout(timer); done(message) })
    }),
    close: () => socket.close()
  }
  socket.onerror = () => reject(new Error('cable connection failed'))
  socket.onmessage = ({ data }) => {
    const event = JSON.parse(data)
    if (event.type === 'welcome') channels.forEach((id) => socket.send(JSON.stringify({ command: 'subscribe', identifier: JSON.stringify(id) })))
    else if (event.type === 'confirm_subscription') { if (++confirmed === channels.length) { clearTimeout(timeout); resolve(client) } }
    else if (event.type === 'reject_subscription') { clearTimeout(timeout); socket.close(); reject(new Error('rejected')) }
    else if (!event.type && event.message) waiting.length ? waiting.shift()(event.message) : inbox.push(event.message)
  }
})

const play = async (color, expected) => {
  const codename = 'smoke'
  const created = await (await fetch(api, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ codename }) })).json()
  const game = await (await fetch(`${api}/${created.game_id}?codename=${codename}`)).json()
  assert(game.cells?.length === 25, `game ${created.game_id} created with 25 cards`)

  const channel = { channel: 'GameChannel', game_id: created.game_id, codename }
  const timer = { channel: 'TimerChannel', timer_id: created.game_id, codename }
  const [one, two] = await Promise.all([player([channel, timer]), player([channel, timer])])

  one.send(timer, { timer: 'start' })
  const starts = await Promise.all([one.next(), two.next()])
  assert(starts.every((message) => message.timer === 'start'), 'timer start reaches both players')

  let last
  for (const cell of game.cells.filter((c) => c.color === color)) {
    one.send(channel, { cell_id: cell.cell_id })
    const [mine, theirs] = await Promise.all([one.next(), two.next()])
    if (JSON.stringify(mine) !== JSON.stringify(theirs)) throw new Error('FAILED: players saw different boards')
    last = theirs
  }
  assert(last.result === expected, `both players see "${expected}"`)
  one.close(); two.close()
  return created.game_id
}

await play('red-agent', 'Red team wins!')
await play('blue-agent', 'Blue team wins!')
const id = await play('assassin', 'Assassin contacted. Game over.')
const refused = await player([{ channel: 'GameChannel', game_id: id, codename: 'wrong' }]).then(() => false, (e) => e.message === 'rejected')
assert(refused, 'wrong codename cannot join the live channel')

// The party moves on together: one player asks, the other is told.
const post = (id, action, body = {}) => fetch(`${api}/${id}/${action}`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ codename: 'smoke', ...body }) }).then((r) => r.json())
const watcher = await player([{ channel: 'GameChannel', game_id: id, codename: 'smoke' }])
const scored = await post(id, 'assassin_team', { team: 'red' })
assert(scored.party.blue_wins === 1 && (await watcher.next()).party.blue_wins === 1, 'assassin win reaches the other player')
const next = await post(id, 'next_game')
assert((await watcher.next()).next_game_id === next.game_id, 'next game reaches the other player')
const missed = await (await fetch(`${api}/${id}?codename=smoke`)).json()
assert(missed.next_game_id === next.game_id, 'a player who missed it can still find the next game')
watcher.close()
console.log('All smoke checks passed')
process.exit(0)
