"""Exits 0 when this process can open a TCP connection, 1 when it cannot.

It starts its own listener on 127.0.0.1 and connects to it, so it needs no outside host. With
the network denied, the bind or the connect fails, which is the point: a check that needs the
network must fail under the gate's sandbox.
"""
import socket
import sys


def main():
    try:
        server = socket.socket()
        server.bind(("127.0.0.1", 0))
        server.listen(1)
        client = socket.create_connection(server.getsockname(), timeout=3)
        client.close()
        server.close()
    except OSError as e:
        sys.stderr.write("net_probe.py: network unavailable (%s)\n" % e)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
