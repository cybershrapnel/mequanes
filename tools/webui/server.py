#!/usr/bin/env python3
"""webui — human-facing browser UI for the mequanes NES toolbelt.

Puts the agent's tools (nesdiag / ramtools / nesemu) behind a local web server
so a human can *use* them or *watch an agent use them*: live emulator frame,
hex memory view, OAM/sprite table, zero-page watch, and the cheat engine
(search / freeze / poke).  Every mutating call is appended to an action log the
dashboard streams, so an agent driving the same session is visible live.

Run:
    python tools/webui/server.py [port]        # default 8765
    then open http://localhost:8765

Agent side (same session the UI shows):
    curl -s localhost:8765/api/boot -d '{"rom":"rom/build/defender.nes"}'
    curl -s localhost:8765/api/run  -d '{"frames":60,"hold":8}'
"""
import sys, os, json, struct, zlib, time, base64
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlparse, parse_qs
import threading

_HERE = os.path.dirname(os.path.abspath(__file__))          # tools/webui
_TOOLS = os.path.dirname(_HERE)                             # tools
_REPO = os.path.dirname(_TOOLS)                             # repo root
for _p in (_TOOLS, _REPO):
    if _p not in sys.path:
        sys.path.insert(0, _p)

from ramtools import RamTools
from cpu6502 import Cpu6502
from iotrace import IoTracer, annotate
from nesdiag import NesSession

INDEX = os.path.join(_HERE, "index.html")
DEFAULT_ROM = os.path.join(_REPO, "rom", "build", "defender.nes")

_rt = None                       # global RamTools session (shared UI + agent)
_dbg = None                      # global Cpu6502 debugger (shares _rt.s session)
_io = None                       # global IoTracer (patches the shared session's bus)
_lock = threading.Lock()
_log = []                        # action log: [{t, action, detail}]


def log(action, detail=""):
    _log.append({"t": time.time(), "action": action, "detail": detail})
    if len(_log) > 300:
        del _log[:len(_log) - 300]


def png_bytes(w, h, rgb):
    """In-memory PNG (same construction as nesemu.write_png)."""
    def chunk(typ, data):
        c = struct.pack(">I", len(data)) + typ + data
        return c + struct.pack(">I", zlib.crc32(typ + data) & 0xFFFFFFFF)
    raw = b"".join(b"\x00" + bytes(rgb[y * w * 3:(y + 1) * w * 3]) for y in range(h))
    return (b"\x89PNG\r\n\x1a\n"
            + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw, 9))
            + chunk(b"IEND", b""))


def _i(v, d=0):
    return int(v, 0) if isinstance(v, str) else int(v)


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def _json(self, obj, code=200):
        body = json.dumps(obj).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Access-Control-Allow-Origin", "*")
        self.end_headers()
        self.wfile.write(body)

    def _send(self, data, ctype, code=200):
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Access-Control-Allow-Origin", "*")
        self.end_headers()
        self.wfile.write(data)

    def _body(self):
        n = int(self.headers.get("Content-Length", 0))
        return json.loads(self.rfile.read(n) or b"{}")

    def do_OPTIONS(self):
        self.send_response(204)
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET,POST,OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")
        self.end_headers()

    def do_GET(self):
        u = urlparse(self.path)
        p, q = u.path, parse_qs(u.query)
        try:
            with _lock:
                if p in ("/", "/index.html"):
                    self._send(open(INDEX, "rb").read(), "text/html; charset=utf-8")
                elif p == "/api/frame":
                    if _rt is None:
                        self._json({"error": "no session — POST /api/boot"}, 400)
                    else:
                        self._send(png_bytes(256, 240, _rt.s.render()), "image/png")
                elif p == "/api/state":
                    if _rt is None:
                        self._json({"booted": False})
                    else:
                        self._json({"booted": True,
                                    "rom": os.path.basename(_rt.s.path),
                                    "frame": _rt.s.frame,
                                    "frozen": {"0x%04X" % a: v for a, v in _rt.frozen.items()}})
                elif p == "/api/memory":
                    if _rt is None:
                        self._json({"error": "no session"}, 400); return
                    addr = _i(q.get("addr", ["0"])[0]); ln = _i(q.get("len", ["256"])[0])
                    self._json({"addr": addr, "bytes": list(_rt.s.ram[addr:addr + ln])})
                elif p == "/api/oam":
                    if _rt is None:
                        self._json({"error": "no session"}, 400); return
                    self._json({"sprites": [dict(i=i, **_rt.s.sprite(i)) for i in range(8)]})
                elif p == "/api/zp":
                    if _rt is None:
                        self._json({"error": "no session"}, 400); return
                    addrs = [_i(x) for x in q.get("addrs", ["0x1C"])[0].split(",") if x.strip()]
                    self._json({"values": {"0x%04X" % a: _rt.s.zp(a) for a in addrs}})
                elif p == "/api/log":
                    self._json({"log": _log[-60:]})
                elif p == "/api/cpu/state":
                    if _dbg is None:
                        self._json({"error": "no session"}, 400); return
                    self._json(_dbg.state())
                elif p == "/api/cpu/bps":
                    if _dbg is None:
                        self._json({"error": "no session"}, 400); return
                    self._json({"breakpoints": _dbg.bp_list()})
                elif p == "/api/cpu/disasm":
                    if _dbg is None:
                        self._json({"error": "no session"}, 400); return
                    addr = q.get("addr", [None])[0]
                    cnt = int(q.get("count", ["12"])[0])
                    a = int(addr, 0) if addr else None
                    self._json({"instructions": _dbg.disasm(addr=a, count=cnt)})
                elif p == "/api/io/stats":
                    if _io is None:
                        self._json({"error": "no session"}, 400); return
                    filt = q.get("filter", ["io"])[0]
                    self._json({"stats": [[list(k), v] for k, v in _io.stats(filt)]})
                elif p == "/api/io/events":
                    if _io is None:
                        self._json({"error": "no session"}, 400); return
                    filt = q.get("filter", ["io"])[0]
                    lim = int(q.get("limit", ["40"])[0])
                    evs = _io.recent(lim, filt)
                    for e in evs:
                        e["name"] = annotate(e["addr"])
                    self._json({"events": evs})
                elif p == "/api/chr":
                    if _rt is None:
                        self._json({"error": "no session"}, 400); return
                    cb = bytes(_rt.s.bus.ppu.chr)
                    self._json({"chr_b64": base64.b64encode(cb).decode(),
                                "size": len(cb)})
                else:
                    self._json({"error": "not found"}, 404)
        except Exception as e:
            self._json({"error": "%s: %s" % (type(e).__name__, e)}, 500)

    def do_POST(self):
        global _rt, _dbg, _io
        u = urlparse(self.path)
        p = u.path
        b = self._body()
        try:
            with _lock:
                if p == "/api/boot":
                    rom = b.get("rom") or DEFAULT_ROM
                    ses = NesSession(rom)
                    _rt = RamTools(rom, session=ses)
                    _dbg = Cpu6502(rom, session=ses)
                    _io = IoTracer(rom, session=ses)
                    log("boot", os.path.basename(rom))
                    self._json({"ok": True, "rom": rom})
                elif p == "/api/run":
                    if _rt is None:
                        self._json({"error": "no session"}, 400); return
                    n = _i(b.get("frames", 1)); hold = _i(b.get("hold", 0))
                    _rt.run(n, input_fn=lambda f: hold)
                    log("run", "%d frames hold=0x%02X" % (n, hold))
                    self._json({"ok": True, "frame": _rt.s.frame})
                elif p == "/api/freeze":
                    if _rt is None:
                        self._json({"error": "no session"}, 400); return
                    a, v = _i(b["addr"]), _i(b["val"])
                    _rt.freeze(a, v); log("freeze", "0x%04X=0x%02X" % (a, v))
                    self._json({"ok": True})
                elif p == "/api/unfreeze":
                    if _rt is None:
                        self._json({"error": "no session"}, 400); return
                    a = _i(b["addr"]); _rt.unfreeze(a); log("unfreeze", "0x%04X" % a)
                    self._json({"ok": True})
                elif p == "/api/poke":
                    if _rt is None:
                        self._json({"error": "no session"}, 400); return
                    a, v = _i(b["addr"]), _i(b["val"])
                    _rt.poke(a, v); log("poke", "0x%04X=0x%02X" % (a, v))
                    self._json({"ok": True})
                elif p == "/api/search":
                    if _rt is None:
                        self._json({"error": "no session"}, 400); return
                    v = _i(b["value"]); c = _rt.search(v)
                    log("search", "value=%d -> %d cand" % (v, len(c)))
                    self._json({"candidates": ["0x%04X" % x for x in c[:64]]})
                elif p == "/api/cpu/step":
                    if _dbg is None:
                        self._json({"error": "no session"}, 400); return
                    st = _dbg.step(); log("step", "PC=$%04X" % st["pc"])
                    self._json(st)
                elif p == "/api/cpu/run":
                    if _dbg is None:
                        self._json({"error": "no session"}, 400); return
                    n = _i(b.get("steps", 100)); st = _dbg.run(n)
                    log("run-cpu", "%d steps -> PC=$%04X" % (n, st["pc"]))
                    self._json(st)
                elif p == "/api/cpu/bp":
                    if _dbg is None:
                        self._json({"error": "no session"}, 400); return
                    a = _i(b["addr"]); _dbg.set_bp(a); log("bp", "set 0x%04X" % a)
                    self._json({"breakpoints": _dbg.bp_list()})
                elif p == "/api/cpu/unbp":
                    if _dbg is None:
                        self._json({"error": "no session"}, 400); return
                    a = _i(b["addr"]); _dbg.del_bp(a); log("bp", "del 0x%04X" % a)
                    self._json({"breakpoints": _dbg.bp_list()})
                elif p == "/api/cpu/runbp":
                    if _dbg is None:
                        self._json({"error": "no session"}, 400); return
                    r = _dbg.run_until_bp()
                    log("run-bp", "%d steps %s" % (r["steps"], "HIT" if r["hit"] else "max"))
                    self._json(r)
                elif p == "/api/io/clear":
                    if _io is None:
                        self._json({"error": "no session"}, 400); return
                    _io.clear(); log("io-clear", "")
                    self._json({"ok": True})
                else:
                    self._json({"error": "not found"}, 404)
        except Exception as e:
            self._json({"error": "%s: %s" % (type(e).__name__, e)}, 500)


def main():
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8765
    srv = ThreadingHTTPServer(("127.0.0.1", port), Handler)
    print("mequanes webui — http://localhost:%d  (Ctrl-C to stop)" % port)
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()