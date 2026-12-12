#!/usr/bin/env python3
"""Teste de integração do servidor UNITECH Remote (hbbs + hbbr com -k _).

Fala o protocolo real de rendezvous do RustDesk (protobuf de server/libs/hbb_common/protos)
e verifica: registro de ID, envio de chave do dispositivo, consulta de presença, rejeição de
chave incorreta, encaminhamento do pedido de conexão ao dispositivo, ID inexistente e
rejeição de chave incorreta no relay e aceitação da chave correta no relay.

Uso: python3 server_smoke_test.py <host> <chave_publica_do_servidor>
Requisitos: pip install protobuf grpcio-tools
"""
import os
import socket
import time
import struct
import subprocess
import sys
import tempfile
import uuid

HERE = os.path.dirname(os.path.abspath(__file__))
PROTO_DIR = next(
    d for d in (
        os.path.join(HERE, "protos"),  # pacote do servidor
        os.path.join(HERE, "..", "..", "server", "libs", "hbb_common", "protos"),  # repositório
    )
    if os.path.isfile(os.path.join(d, "rendezvous.proto"))
)


def load_proto():
    out = tempfile.mkdtemp(prefix="unitech-proto-")
    subprocess.run(
        [sys.executable, "-m", "grpc_tools.protoc", f"-I{PROTO_DIR}", f"--python_out={out}",
         os.path.join(PROTO_DIR, "rendezvous.proto")],
        check=True,
    )
    sys.path.insert(0, out)
    import rendezvous_pb2  # noqa: E402
    return rendezvous_pb2


def frame(data: bytes) -> bytes:
    n = len(data)
    if n <= 0x3F:
        return bytes([n << 2]) + data
    if n <= 0x3FFF:
        return struct.pack("<H", (n << 2) | 1) + data
    raise ValueError("mensagem grande demais para o teste")


def read_frame(sock: socket.socket) -> bytes:
    def recv_exact(k):
        buf = b""
        while len(buf) < k:
            chunk = sock.recv(k - len(buf))
            if not chunk:
                raise ConnectionError("conexão fechada pelo servidor")
            buf += chunk
        return buf

    first = recv_exact(1)[0]
    size = (first & 3) + 1
    head = bytes([first]) + recv_exact(size - 1)
    n = int.from_bytes(head, "little") >> 2
    return recv_exact(n)


def main():
    host, key = sys.argv[1], sys.argv[2]
    pb = load_proto()
    peer_id = "9" + str(uuid.uuid4().int)[:8]
    results = []

    def check(name, cond, detail=""):
        results.append((name, bool(cond), detail))
        print(f"[{'OK ' if cond else 'FALHA'}] {name} {detail}")

    # Dispositivo A (controlado) via UDP 21116
    udp = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    udp.settimeout(5)
    msg = pb.RendezvousMessage()
    msg.register_peer.id = peer_id
    msg.register_peer.serial = 0
    udp.sendto(msg.SerializeToString(), (host, 21116))
    r = pb.RendezvousMessage.FromString(udp.recv(4096))
    check("1. Registro de ID (RegisterPeer)", r.WhichOneof("union") == "register_peer_response"
          and r.register_peer_response.request_pk, f"id={peer_id}")

    msg = pb.RendezvousMessage()
    msg.register_pk.id = peer_id
    msg.register_pk.uuid = uuid.uuid4().bytes
    msg.register_pk.pk = os.urandom(32)
    udp.sendto(msg.SerializeToString(), (host, 21116))
    r = pb.RendezvousMessage.FromString(udp.recv(4096))
    check("2. Registro da chave do dispositivo (RegisterPk)",
          r.WhichOneof("union") == "register_pk_response" and r.register_pk_response.result == 0)

    # Consulta de presença (porta 21115)
    with socket.create_connection((host, 21115), timeout=5) as t:
        msg = pb.RendezvousMessage()
        msg.online_request.id = "000000000"
        msg.online_request.peers.append(peer_id)
        t.sendall(frame(msg.SerializeToString()))
        r = pb.RendezvousMessage.FromString(read_frame(t))
        states = r.online_response.states
        check("3. Dispositivo aparece online (OnlineRequest)", len(states) > 0 and states[0] & 0x80)

    # Cliente B com chave errada
    with socket.create_connection((host, 21116), timeout=5) as t:
        msg = pb.RendezvousMessage()
        msg.punch_hole_request.id = peer_id
        msg.punch_hole_request.licence_key = "chave-invalida"
        t.sendall(frame(msg.SerializeToString()))
        r = pb.RendezvousMessage.FromString(read_frame(t))
        check("4. Chave incorreta é recusada (LICENSE_MISMATCH)",
              r.punch_hole_response.failure == pb.PunchHoleResponse.LICENSE_MISMATCH)

    # Cliente B com chave correta: o servidor deve avisar o dispositivo A
    with socket.create_connection((host, 21116), timeout=5) as t:
        msg = pb.RendezvousMessage()
        msg.punch_hole_request.id = peer_id
        msg.punch_hole_request.licence_key = key
        msg.punch_hole_request.version = "1.5.4"
        t.sendall(frame(msg.SerializeToString()))
        got = None
        try:
            while True:
                m = pb.RendezvousMessage.FromString(udp.recv(4096))
                if m.WhichOneof("union") in ("punch_hole", "fetch_local_addr"):
                    got = m.WhichOneof("union")
                    break
        except socket.timeout:
            pass
        check("5. Pedido de conexão encaminhado ao dispositivo", got is not None, f"({got})")

    with socket.create_connection((host, 21116), timeout=5) as t:
        msg = pb.RendezvousMessage()
        msg.punch_hole_request.id = "123000999"
        msg.punch_hole_request.licence_key = key
        t.sendall(frame(msg.SerializeToString()))
        r = pb.RendezvousMessage.FromString(read_frame(t))
        check("6. ID inexistente é informado (ID_NOT_EXIST)",
              r.punch_hole_response.failure == pb.PunchHoleResponse.ID_NOT_EXIST)

    # Relay (21117) com chave errada: conexão deve ser encerrada
    with socket.create_connection((host, 21117), timeout=5) as t:
        msg = pb.RendezvousMessage()
        msg.request_relay.uuid = str(uuid.uuid4())
        msg.request_relay.licence_key = "chave-invalida"
        t.sendall(frame(msg.SerializeToString()))
        closed = False
        try:
            closed = t.recv(1) == b""
        except (ConnectionResetError, socket.timeout):
            closed = isinstance(sys.exc_info()[1], ConnectionResetError)
        check("7. Relay recusa chave incorreta", closed)

    # Relay (21117) com a chave correta: a conexão deve ficar aberta aguardando o par.
    # Detecta HBBR e HBBS usando chaves diferentes (o que derruba toda sessão via relay).
    with socket.create_connection((host, 21117), timeout=5) as t:
        msg = pb.RendezvousMessage()
        msg.request_relay.uuid = str(uuid.uuid4())
        msg.request_relay.licence_key = key
        t.sendall(frame(msg.SerializeToString()))
        t.settimeout(2)
        kept_open = False
        try:
            kept_open = t.recv(1) != b""
        except socket.timeout:
            kept_open = True
        except ConnectionResetError:
            kept_open = False
        check("8. Relay aceita a chave correta do servidor", kept_open)

    # Sessão completa pelo relay: dois lados com o mesmo uuid são pareados pelo HBBR e os dados
    # passam nos dois sentidos (é o caminho usado quando a conexão direta P2P não é possível).
    sid = str(uuid.uuid4())
    def relay_side():
        t = socket.create_connection((host, 21117), timeout=8)
        m = pb.RendezvousMessage()
        m.request_relay.uuid = sid
        m.request_relay.licence_key = key
        t.sendall(frame(m.SerializeToString()))
        return t
    paired = False
    try:
        a = relay_side()
        time.sleep(1)
        b = relay_side()
        time.sleep(1)
        a.sendall(frame(b"unitech-relay-a-para-b"))
        got_b = read_frame(b)
        b.sendall(frame(b"unitech-relay-b-para-a"))
        got_a = read_frame(a)
        paired = got_b == b"unitech-relay-a-para-b" and got_a == b"unitech-relay-b-para-a"
        a.close(); b.close()
    except Exception as e:  # noqa: BLE001
        print(f"    relay: {e}")
    check("9. Sessão via relay: dados nos dois sentidos", paired)

    udp.close()
    failed = [n for n, ok, _ in results if not ok]
    print(f"\n{len(results) - len(failed)}/{len(results)} verificações aprovadas")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
