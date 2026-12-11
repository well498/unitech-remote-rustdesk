#!/usr/bin/env python3
"""Verifica no HBBS (porta 21115) se um ID está online. Uso: check_online.py <host> <id>"""
import os
import socket
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from server_smoke_test import frame, load_proto, read_frame  # noqa: E402


def main():
    host, peer_id = sys.argv[1], sys.argv[2]
    pb = load_proto()
    with socket.create_connection((host, 21115), timeout=5) as t:
        msg = pb.RendezvousMessage()
        msg.online_request.id = "000000000"
        msg.online_request.peers.append(peer_id)
        t.sendall(frame(msg.SerializeToString()))
        r = pb.RendezvousMessage.FromString(read_frame(t))
    states = r.online_response.states
    online = len(states) > 0 and bool(states[0] & 0x80)
    print(f"id={peer_id} online={online}")
    sys.exit(0 if online else 1)


if __name__ == "__main__":
    main()
