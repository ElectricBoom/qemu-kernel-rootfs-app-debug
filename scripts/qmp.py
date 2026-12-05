#!/usr/bin/env python3
import json
import socket
import sys


def receive(sock):
    data = bytearray()
    while True:
        chunk = sock.recv(4096)
        if not chunk:
            raise RuntimeError("unexpected EOF from QMP")
        data.extend(chunk)
        if b"\r\n" in data or b"\n" in data:
            return data.decode("utf-8", errors="replace").strip()


def main():
    if len(sys.argv) != 3:
        print(f"usage: {sys.argv[0]} SOCKET COMMAND", file=sys.stderr)
        return 2
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as sock:
        sock.settimeout(5)
        sock.connect(sys.argv[1])
        receive(sock)
        for command in ({"execute": "qmp_capabilities"}, {"execute": sys.argv[2]}):
            sock.sendall(json.dumps(command).encode() + b"\n")
            while True:
                response = receive(sock)
                print(response)
                if '"return"' in response or '"error"' in response:
                    break
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
