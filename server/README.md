# Trump Cards – Server

The server for online games is a small relay. It does not know the rules of the game: it creates rooms, hands out game codes and sends every event of a game to all players of the room in the same order. Because every client applies the same events to the same rules, all players see the same game.

## Run

```bash
pip install "websockets>=15,<16"
python server.py            # listens on 0.0.0.0:$PORT (default 8000)
python -m unittest          # run the tests
```

The client connects to `wss://…` by default. To use another server, build the client with `--dart-define=WS_URL=ws://localhost:8000`.

With Docker (for example Google Cloud Run, which sets `PORT`):

```bash
docker build -t trump-cards-server .
docker run -p 8080:8080 trump-cards-server
```

`GET /healthz` answers `200 OK`. Raise the request timeout of the hosting service (Cloud Run: up to 60 minutes), because a game is one long WebSocket connection. Clients reconnect and catch up when the connection drops.

## Protocol

JSON text messages with a `type` field. Rooms hold 2–4 players.

| Client → Server | Fields | Purpose |
| --- | --- | --- |
| `create` | `name`, `info` (any object, shown in the lobby) | Create a room, become host |
| `join` | `name`, `code` | Join a room that has not started |
| `quick` | `name`, `deck` | Find a random opponent that wants the same deck |
| `start` | `players` (number of players), `data` (any object) | Host starts the game |
| `event` | `data` (any object) | Game event, sent to everybody including the sender |
| `rejoin` | `code`, `token`, `since` | Reconnect and receive the events after sequence number `since` |
| `leave` | | Leave immediately |
| `ping` | | Answered with `pong` |

| Server → Client | Fields | Purpose |
| --- | --- | --- |
| `joined` | `code`, `you`, `host`, `players`, `token`, `info`, `started` | You are in a room |
| `players` | `you`, `host`, `players` | The lobby changed |
| `waiting` | | Waiting for a quick match opponent |
| `started` | `seq`, `players`, `data` | The game starts (sequence number 0) |
| `event` | `seq`, `from`, `data` | Game event of the player at seat `from` |
| `left` | `seq`, `index` | A player left the game for good |
| `presence` | `index`, `online` | A player lost or regained the connection |
| `error` | `reason` | Request refused |

`started`, `event` and `left` carry a sequence number and are kept for the lifetime of the room. A player who reconnects within 90 seconds with its `token` gets the ones it missed.
