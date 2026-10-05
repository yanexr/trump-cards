"""Relay server for Trump Cards online games.

The server does not know the rules of the game. It manages rooms, hands out
game codes and broadcasts every game event to all players of a room in the
same order. A log of the events lets players who lost their connection catch up.
"""

import argparse
import asyncio
import json
import logging
import os
import random
import secrets
from dataclasses import dataclass, field
from http import HTTPStatus

import websockets
from websockets.exceptions import ConnectionClosed

MAX_PLAYERS = 4
MAX_MESSAGE_BYTES = 2 * 1024 * 1024
RECONNECT_GRACE_SECONDS = 90

log = logging.getLogger("trump-cards")


class GameError(Exception):
    pass


@dataclass
class Seat:
    name: str
    token: str = field(default_factory=lambda: secrets.token_urlsafe(12))
    ws: object = None
    gone: bool = False
    timer: asyncio.Task | None = None


@dataclass
class Room:
    code: str
    info: dict
    seats: list[Seat] = field(default_factory=list)
    started: bool = False
    host: int = 0
    events: list[dict] = field(default_factory=list)


rooms: dict[str, Room] = {}
waiting: dict[str, list[tuple[object, str]]] = {}


async def send(ws, message: dict) -> None:
    try:
        await ws.send(json.dumps(message, separators=(",", ":")))
    except ConnectionClosed:
        pass


async def broadcast(room: Room, message: dict, record: bool = False) -> None:
    if record:
        message["seq"] = len(room.events)
        room.events.append(message)
    await asyncio.gather(*(send(s.ws, message) for s in room.seats if s.ws and not s.gone))


def joined_message(room: Room, index: int) -> dict:
    return {
        "type": "joined",
        "code": room.code,
        "you": index,
        "host": room.host,
        "players": [s.name for s in room.seats],
        "token": room.seats[index].token,
        "info": room.info,
        "started": room.started,
    }


async def broadcast_players(room: Room) -> None:
    for index, seat in enumerate(room.seats):
        if seat.ws:
            await send(seat.ws, {
                "type": "players",
                "you": index,
                "host": room.host,
                "players": [s.name for s in room.seats],
            })


def clean_name(value) -> str:
    name = str(value or "").strip()[:20]
    if not name:
        raise GameError("A name is required.")
    return name


def new_code() -> str:
    for _ in range(1000):
        code = f"{random.randrange(10000):04d}"
        if code not in rooms:
            return code
    raise GameError("The server is full. Please try again later.")


def create_room(info: dict) -> Room:
    room = Room(new_code(), info if isinstance(info, dict) else {})
    rooms[room.code] = room
    return room


async def handle_create(ws, state, msg):
    room = create_room(msg.get("info"))
    room.seats.append(Seat(clean_name(msg.get("name")), ws=ws))
    state["room"], state["index"] = room, 0
    await send(ws, joined_message(room, 0))


async def handle_join(ws, state, msg):
    room = rooms.get(str(msg.get("code")))
    name = clean_name(msg.get("name"))
    if room is None:
        raise GameError("This game does not exist.")
    if room.started:
        raise GameError("This game has already started.")
    if len(room.seats) >= MAX_PLAYERS:
        raise GameError("This game is full.")
    if any(s.name.lower() == name.lower() for s in room.seats):
        raise GameError("This name is already taken in this game.")
    room.seats.append(Seat(name, ws=ws))
    state["room"], state["index"] = room, len(room.seats) - 1
    await send(ws, joined_message(room, state["index"]))
    await broadcast_players(room)


async def handle_quick(ws, state, msg):
    name = clean_name(msg.get("name"))
    key = str(msg.get("deck"))
    queue = waiting.setdefault(key, [])
    queue[:] = [(w, n) for w, n in queue if w is not ws and w.state.name == "OPEN"]
    if not queue:
        queue.append((ws, name))
        state["queue"] = key
        await send(ws, {"type": "waiting"})
        return
    other_ws, other_name = queue.pop(0)
    if other_name.lower() == name.lower():
        name = f"{name} 2"
    room = create_room({"quick": True, "deck": key})
    room.seats = [Seat(other_name, ws=other_ws), Seat(name, ws=ws)]
    other_state = states[other_ws]
    other_state.update(room=room, index=0, queue=None)
    state.update(room=room, index=1, queue=None)
    await send(other_ws, joined_message(room, 0))
    await send(ws, joined_message(room, 1))


async def handle_rejoin(ws, state, msg):
    room = rooms.get(str(msg.get("code")))
    seat = next((s for s in room.seats if s.token == msg.get("token")), None) if room else None
    if seat is None or seat.gone:
        raise GameError("This game is no longer available.")
    index = room.seats.index(seat)
    if seat.timer:
        seat.timer.cancel()
        seat.timer = None
    old = seat.ws
    seat.ws = ws
    state["room"], state["index"] = room, index
    if old is not None and old is not ws:
        await old.close()
    await send(ws, joined_message(room, index))
    since = int(msg.get("since", -1))
    for event in room.events[since + 1:]:
        await send(ws, event)
    await broadcast(room, {"type": "presence", "index": index, "online": True})


async def handle_start(ws, state, msg):
    room, index = state.get("room"), state.get("index")
    if room is None or index != room.host:
        raise GameError("Only the host can start the game.")
    if room.started:
        raise GameError("This game has already started.")
    if len(room.seats) < 2 or msg.get("players") != len(room.seats):
        raise GameError("The players have changed. Please try again.")
    if not isinstance(msg.get("data"), dict):
        raise GameError("Invalid game data.")
    room.started = True
    await broadcast(room, {"type": "started", "players": [s.name for s in room.seats], "data": msg["data"]}, record=True)


async def handle_event(ws, state, msg):
    room, index = state.get("room"), state.get("index")
    if room is None or not room.started:
        raise GameError("The game has not started.")
    await broadcast(room, {"type": "event", "from": index, "data": msg.get("data")}, record=True)


async def handle_leave(ws, state, msg):
    await drop(ws, state, immediate=True)


async def handle_ping(ws, state, msg):
    await send(ws, {"type": "pong"})


HANDLERS = {
    "ping": handle_ping,
    "create": handle_create,
    "join": handle_join,
    "quick": handle_quick,
    "rejoin": handle_rejoin,
    "start": handle_start,
    "event": handle_event,
    "leave": handle_leave,
}

states: dict[object, dict] = {}


async def give_up(room: Room, seat: Seat) -> None:
    if seat.gone:
        return
    seat.gone = True
    seat.ws = None
    await broadcast(room, {"type": "left", "index": room.seats.index(seat)}, record=True)
    if all(s.gone for s in room.seats):
        rooms.pop(room.code, None)


async def grace_period(room: Room, seat: Seat) -> None:
    await asyncio.sleep(RECONNECT_GRACE_SECONDS)
    await give_up(room, seat)


async def drop(ws, state, immediate: bool = False) -> None:
    key = state.get("queue")
    if key and key in waiting:
        waiting[key] = [(w, n) for w, n in waiting[key] if w is not ws]
    room, index = state.get("room"), state.get("index")
    if room is None or index is None or index >= len(room.seats):
        return
    seat = room.seats[index]
    if seat.ws is not ws:
        return
    state["room"] = state["index"] = None
    if not room.started:
        room.seats.pop(index)
        if not room.seats:
            rooms.pop(room.code, None)
            return
        if index == room.host:
            room.host = 0
        elif index < room.host:
            room.host -= 1
        for other_ws, other_state in states.items():
            if other_state.get("room") is room and other_state["index"] > index:
                other_state["index"] -= 1
        await broadcast_players(room)
    elif immediate:
        await give_up(room, seat)
    else:
        seat.ws = None
        seat.timer = asyncio.create_task(grace_period(room, seat))
        await broadcast(room, {"type": "presence", "index": index, "online": False})


async def connection(ws) -> None:
    state: dict = {"room": None, "index": None, "queue": None}
    states[ws] = state
    try:
        async for raw in ws:
            try:
                msg = json.loads(raw)
                handler = HANDLERS[msg["type"]]
                if state["room"] is not None and msg["type"] in ("create", "join", "quick"):
                    raise GameError("You are already in a game.")
                await handler(ws, state, msg)
            except GameError as error:
                await send(ws, {"type": "error", "reason": str(error)})
            except (ValueError, KeyError, TypeError, AttributeError):
                await send(ws, {"type": "error", "reason": "Invalid message."})
    except ConnectionClosed:
        pass
    finally:
        await drop(ws, state)
        states.pop(ws, None)


async def health_check(conn, request):
    if request.path == "/healthz":
        return conn.respond(HTTPStatus.OK, "OK\n")


async def main(host: str, port: int) -> None:
    async with websockets.serve(
        connection,
        host,
        port,
        max_size=MAX_MESSAGE_BYTES,
        ping_interval=20,
        ping_timeout=20,
        process_request=health_check,
    ):
        log.info("Listening on %s:%d", host, port)
        await asyncio.Future()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--host", default="0.0.0.0")
    parser.add_argument("--port", type=int, default=int(os.environ.get("PORT", 8000)))
    args = parser.parse_args()
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(message)s")
    asyncio.run(main(args.host, args.port))
