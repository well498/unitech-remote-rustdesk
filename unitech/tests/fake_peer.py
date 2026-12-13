#!/usr/bin/env python3
"""Dispositivo simulado no servidor UNITECH, para testar clientes (Android) sem outro computador.

Registra um ID no HBBS, mantém-se online e grava em arquivo cada pedido de conexão que o servidor
encaminhar (punch_hole / fetch_local_addr / request_relay). Um pedido encaminhado prova que o
cliente alcançou o servidor UNITECH com a chave pública correta (chave errada é recusada antes).

Uso: fake_peer.py <host> <segundos> <arquivo_id> <arquivo_eventos>
"""
import os
import socket
import sys
import time
import uuid

sys.path.insert(0, __file__.rsplit("/", 1)[0])
from server_smoke_test import load_proto  # noqa: E402


def main():
    host, secs, id_file, ev_file = sys.argv[1], int(sys.argv[2]), sys.argv[3], sys.argv[4]
    pb = load_proto()
    peer_id = "8" + str(uuid.uuid4().int)[:8]
    udp = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    udp.settimeout(2)

    def register():
        m = pb.RendezvousMessage()
        m.register_peer.id = peer_id
        m.register_peer.serial = 0
        udp.sendto(m.SerializeToString(), (host, 21116))

    # registra e só segue com ID + chave do dispositivo confirmados pelo servidor
    # (uuid/pk fixos: trocar a cada tentativa faria o servidor responder UUID_MISMATCH)
    dev_uuid, dev_pk = uuid.uuid4().bytes, os.urandom(32)
    ok = False
    for attempt in range(10):
        if attempt:
            time.sleep(3)
        register()
        try:
            r = pb.RendezvousMessage.FromString(udp.recv(4096))
        except (socket.timeout, OSError) as e:
            print(f"tentativa {attempt + 1}: sem resposta ao registro ({e})", flush=True)
            continue
        print(f"tentativa {attempt + 1}: {r.WhichOneof('union')}", flush=True)
        if r.WhichOneof("union") != "register_peer_response":
            continue
        m = pb.RendezvousMessage()
        m.register_pk.id = peer_id
        m.register_pk.uuid = dev_uuid
        m.register_pk.pk = dev_pk
        udp.sendto(m.SerializeToString(), (host, 21116))
        try:
            r = pb.RendezvousMessage.FromString(udp.recv(4096))
        except (socket.timeout, OSError) as e:
            print(f"tentativa {attempt + 1}: sem resposta à chave ({e})", flush=True)
            continue
        kind = r.WhichOneof("union")
        res = r.register_pk_response.result if kind == "register_pk_response" else None
        print(f"tentativa {attempt + 1}: {kind} result={res}", flush=True)
        if kind == "register_pk_response" and res == 0:
            ok = True
            break
    if not ok:
        print("falha ao registrar o dispositivo simulado", flush=True)
        sys.exit(1)
    open(id_file, "w").write(peer_id)
    print(f"dispositivo simulado online: {peer_id}", flush=True)
    end, last = time.time() + secs, 0.0
    with open(ev_file, "a") as ev:
        while time.time() < end:
            if time.time() - last > 10:
                register()
                last = time.time()
            try:
                msg = pb.RendezvousMessage.FromString(udp.recv(4096))
            except (socket.timeout, OSError):
                continue
            kind = msg.WhichOneof("union")
            if kind in ("punch_hole", "fetch_local_addr", "request_relay"):
                ev.write(f"{time.strftime('%H:%M:%S')} {kind}\n")
                ev.flush()
                print(f"pedido recebido: {kind}", flush=True)


if __name__ == "__main__":
    main()
