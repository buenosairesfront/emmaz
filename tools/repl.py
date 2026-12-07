# manda líneas de lua al REPL de matron (ws://norns.local:5555) y muestra la respuesta
import sys, time, websocket
ws = websocket.create_connection("ws://norns.local:5555", subprotocols=["bus.sp.nanomsg.org"], timeout=3)
for code in sys.argv[1:]:
    ws.send(code + "\n")
    t = time.time(); out = ""
    while time.time() - t < float(__import__("os").environ.get("ESPERA", "1.5")):
        try: out += ws.recv()
        except Exception: break
    print(out.strip())
