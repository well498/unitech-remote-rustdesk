#!/usr/bin/env python3
"""Medição curta do relay (HBBR) pela internet, para dimensionar o limite de banda.

Abre N sessões pareadas no HBBR (mesmo protocolo do cliente: RequestRelay com a chave pública)
e envia dados por T segundos em cada uma, medindo a vazão recebida do outro lado. Ao mesmo
tempo mede o tempo de resposta do Portal (HTTPS). Não grava nada no servidor.

Uso: relay_bench.py <host> <chave_publica> <sessoes> <segundos> <url_portal>
"""
import socket
import statistics
import sys
import threading
import time
import urllib.request
import uuid

sys.path.insert(0, __file__.rsplit("/", 1)[0])
from server_smoke_test import frame, load_proto  # noqa: E402

CHUNK = b"\0" * 16000


def relay_side(pb, host, key, sid):
    t = socket.create_connection((host, 21117), timeout=10)
    m = pb.RendezvousMessage()
    m.request_relay.uuid = sid
    m.request_relay.licence_key = key
    t.sendall(frame(m.SerializeToString()))
    return t


def session(pb, host, key, seconds, out):
    sid = str(uuid.uuid4())
    a = relay_side(pb, host, key, sid)
    time.sleep(0.5)
    b = relay_side(pb, host, key, sid)
    time.sleep(0.5)
    got = [0]
    stop = time.time() + seconds

    def rx():
        b.settimeout(3)
        try:
            while True:
                d = b.recv(65536)
                if not d:
                    break
                got[0] += len(d)
        except OSError:
            pass

    th = threading.Thread(target=rx)
    th.start()
    start = time.time()
    data = frame(CHUNK)
    try:
        while time.time() < stop:
            a.sendall(data)
    except OSError:
        pass
    a.close()
    th.join()
    out.append(got[0] * 8 / (time.time() - start) / 1e6)
    b.close()


def portal_probe(url, seconds, out):
    stop = time.time() + seconds
    while time.time() < stop:
        t0 = time.time()
        try:
            urllib.request.urlopen(url, timeout=10).read()
            out.append((time.time() - t0) * 1000)
        except OSError:
            out.append(-1)
        time.sleep(1)


def main():
    host, key, n, secs, url = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), sys.argv[5]
    pb = load_proto()
    base = []
    portal_probe(url, 10, base)
    rates, during = [], []
    threads = [threading.Thread(target=session, args=(pb, host, key, secs, rates)) for _ in range(n)]
    p = threading.Thread(target=portal_probe, args=(url, secs, during))
    p.start()
    for t in threads:
        t.start()
    for t in threads:
        t.join()
    p.join()
    ok = lambda xs: [x for x in xs if x >= 0]
    print(f"sessões={n} duração={secs}s")
    print("vazão por sessão (Mbit/s): " + ", ".join(f"{r:.1f}" for r in rates))
    print(f"vazão total (Mbit/s): {sum(rates):.1f}")
    print(f"Portal antes: mediana {statistics.median(ok(base)):.0f} ms, falhas {base.count(-1)}")
    print(f"Portal durante: mediana {statistics.median(ok(during)):.0f} ms, máx {max(ok(during)):.0f} ms, falhas {during.count(-1)}")


if __name__ == "__main__":
    main()
