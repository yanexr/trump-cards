import asyncio
import json
import unittest

import websockets

import server


class ServerTest(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        server.rooms.clear()
        server.waiting.clear()
        self.server = await websockets.serve(server.connection, "127.0.0.1", 0, process_request=server.health_check)
        self.url = f"ws://127.0.0.1:{self.server.sockets[0].getsockname()[1]}"
        self.clients = []

    async def asyncTearDown(self):
        for ws in self.clients:
            await ws.close()
        self.server.close()
        await self.server.wait_closed()

    async def connect(self):
        ws = await websockets.connect(self.url)
        self.clients.append(ws)
        return ws

    async def say(self, ws, **message):
        await ws.send(json.dumps(message))

    async def hear(self, ws, type_=None):
        while True:
            message = json.loads(await asyncio.wait_for(ws.recv(), 2))
            if type_ is None or message["type"] == type_:
                return message

    async def lobby(self, count=2):
        host = await self.connect()
        await self.say(host, type="create", name="Alice", info={"deck": "Cars"})
        created = await self.hear(host, "joined")
        guests = []
        for i in range(count - 1):
            guest = await self.connect()
            await self.say(guest, type="join", code=created["code"], name=f"Guest{i}")
            await self.hear(guest, "joined")
            await self.hear(guest, "players")
            guests.append(guest)
        await self.hear(host, "players")
        return created, host, guests

    async def test_create_and_join(self):
        created, host, (guest,) = await self.lobby()
        self.assertEqual(len(created["code"]), 4)
        self.assertEqual(created["info"], {"deck": "Cars"})
        await self.say(host, type="start", players=2, data={"hands": []})
        for ws in (host, guest):
            started = await self.hear(ws, "started")
            self.assertEqual(started["players"], ["Alice", "Guest0"])
            self.assertEqual(started["seq"], 0)

    async def test_join_errors(self):
        created, host, _ = await self.lobby()
        other = await self.connect()
        await self.say(other, type="join", code="0000", name="Bob")
        self.assertIn("does not exist", (await self.hear(other, "error"))["reason"])
        await self.say(other, type="join", code=created["code"], name="alice")
        self.assertIn("taken", (await self.hear(other, "error"))["reason"])

    async def test_game_is_full(self):
        created, host, _ = await self.lobby(4)
        extra = await self.connect()
        await self.say(extra, type="join", code=created["code"], name="Late")
        self.assertIn("full", (await self.hear(extra, "error"))["reason"])

    async def test_events_are_ordered_and_echoed(self):
        created, host, (guest,) = await self.lobby()
        await self.say(host, type="start", players=2, data={})
        await self.hear(host, "started")
        await self.hear(guest, "started")
        await self.say(guest, type="event", data={"t": "choose", "a": 1})
        for ws in (host, guest):
            event = await self.hear(ws, "event")
            self.assertEqual((event["from"], event["seq"], event["data"]["a"]), (1, 1, 1))

    async def test_only_host_can_start(self):
        created, host, (guest,) = await self.lobby()
        await self.say(guest, type="start", players=2, data={})
        self.assertIn("host", (await self.hear(guest, "error"))["reason"])

    async def test_rejoin_replays_missed_events(self):
        created, host, (guest,) = await self.lobby()
        await self.say(host, type="start", players=2, data={})
        await self.hear(guest, "started")
        await guest.close()
        await self.hear(host, "presence")
        await self.say(host, type="event", data={"t": "choose", "a": 0})
        await self.hear(host, "event")

        again = await self.connect()
        await self.say(again, type="rejoin", code=created["code"], token=created["token"], since=-1)
        await self.hear(again, "joined")
        self.assertEqual((await self.hear(again, "started"))["seq"], 0)
        self.assertEqual((await self.hear(again, "event"))["data"]["a"], 0)

    async def test_leaving_a_started_game_is_announced(self):
        created, host, (guest,) = await self.lobby()
        await self.say(host, type="start", players=2, data={})
        await self.hear(guest, "started")
        await self.say(host, type="leave")
        left = await self.hear(guest, "left")
        self.assertEqual(left["index"], 0)

    async def test_leaving_the_lobby_promotes_next_host(self):
        created, host, (guest,) = await self.lobby()
        await self.say(host, type="leave")
        players = await self.hear(guest, "players")
        self.assertEqual((players["players"], players["you"], players["host"]), (["Guest0"], 0, 0))

    async def test_quick_match(self):
        first, second = await self.connect(), await self.connect()
        await self.say(first, type="quick", name="Ann", deck="0")
        await self.hear(first, "waiting")
        await self.say(second, type="quick", name="Ben", deck="0")
        a = await self.hear(first, "joined")
        b = await self.hear(second, "joined")
        self.assertEqual((a["you"], b["you"], a["code"]), (0, 1, b["code"]))
        self.assertEqual(a["players"], ["Ann", "Ben"])

    async def test_quick_match_separates_decks(self):
        first, second = await self.connect(), await self.connect()
        await self.say(first, type="quick", name="Ann", deck="0")
        await self.hear(first, "waiting")
        await self.say(second, type="quick", name="Ben", deck="1")
        await self.hear(second, "waiting")

    async def test_health_check(self):
        port = self.server.sockets[0].getsockname()[1]
        reader, writer = await asyncio.open_connection("127.0.0.1", port)
        writer.write(b"GET /healthz HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n")
        response = await reader.read()
        writer.close()
        self.assertTrue(response.startswith(b"HTTP/1.1 200"))


if __name__ == "__main__":
    unittest.main()
