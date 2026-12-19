"""Companion relay (#236): the one way the offline realm VM reaches the Claude API.

An HTTP CONNECT proxy that accepts only `CONNECT api.anthropic.com:443` and pipes the bytes. TLS stays end to end
between the bridge and Anthropic, so the relay never sees the key or the conversation. It runs on the homelab on
127.0.0.1; an SSH reverse tunnel makes it the VM's 127.0.0.1:3128, and the bridge uses it via https_proxy.

    python3 relay.py [--listen 127.0.0.1:18443]
"""
import argparse
import logging
import socket
import threading

ALLOWED = {("api.anthropic.com", 443)}
MAX_HEADER = 8192


def pipe(src, dst):
    try:
        while True:
            data = src.recv(65536)
            if not data:
                break
            dst.sendall(data)
    except OSError:
        pass
    finally:
        for s in (src, dst):
            try:
                s.shutdown(socket.SHUT_RDWR)
            except OSError:
                pass


def read_head(conn):
    head = b""
    while b"\r\n\r\n" not in head:
        chunk = conn.recv(1024)
        if not chunk or len(head) + len(chunk) > MAX_HEADER:
            return None
        head += chunk
    return head


def target(head):
    """('api.anthropic.com', 443) for an allowed CONNECT request line, else None."""
    try:
        method, authority, _ = head.split(b"\r\n", 1)[0].decode("ascii").split(" ")
        host, port = authority.rsplit(":", 1)
        key = (host.lower(), int(port))
    except ValueError:
        return None
    return key if method == "CONNECT" and key in ALLOWED else None


def handle(conn, addr):
    with conn:
        conn.settimeout(15)
        head = read_head(conn)
        dest = target(head) if head else None
        if not dest:
            logging.warning("refused %s: %r", addr[0], (head or b"")[:80])
            conn.sendall(b"HTTP/1.1 403 Forbidden\r\nContent-Length: 0\r\n\r\n")
            return
        try:
            up = socket.create_connection(dest, timeout=15)
        except OSError as e:
            logging.warning("upstream %s:%d failed: %s", *dest, e)
            conn.sendall(b"HTTP/1.1 502 Bad Gateway\r\nContent-Length: 0\r\n\r\n")
            return
        with up:
            conn.sendall(b"HTTP/1.1 200 Connection established\r\n\r\n")
            conn.settimeout(120)
            up.settimeout(120)
            t = threading.Thread(target=pipe, args=(up, conn), daemon=True)
            t.start()
            pipe(conn, up)
            t.join()
        logging.info("tunnel %s:%d closed", *dest)


def serve(listen):
    host, port = listen.rsplit(":", 1)
    srv = socket.create_server((host, int(port)))
    logging.info("relay listening on %s, allowed %s", listen, sorted(ALLOWED))
    while True:
        conn, addr = srv.accept()
        threading.Thread(target=handle, args=(conn, addr), daemon=True).start()


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--listen", default="127.0.0.1:18443")
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
    serve(ap.parse_args().listen)
