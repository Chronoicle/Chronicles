import socket
import threading
import unittest

import relay


class RelayTest(unittest.TestCase):
    def test_only_anthropic_connect_allowed(self):
        self.assertEqual(relay.target(b"CONNECT api.anthropic.com:443 HTTP/1.1\r\n\r\n"), ("api.anthropic.com", 443))
        self.assertEqual(relay.target(b"CONNECT API.Anthropic.com:443 HTTP/1.1\r\n\r\n"), ("api.anthropic.com", 443))
        for bad in (b"CONNECT evil.example:443 HTTP/1.1\r\n\r\n", b"CONNECT api.anthropic.com:80 HTTP/1.1\r\n\r\n",
                    b"GET http://api.anthropic.com/ HTTP/1.1\r\n\r\n", b"CONNECT api.anthropic.com.evil:443 HTTP/1.1\r\n\r\n",
                    b"CONNECT api.anthropic.com:443x HTTP/1.1\r\n\r\n", b"garbage\r\n\r\n"):
            self.assertIsNone(relay.target(bad), bad)

    def test_refused_request_gets_403_and_no_upstream(self):
        a, b = socket.socketpair()
        t = threading.Thread(target=relay.handle, args=(b, ("127.0.0.1", 0)))
        t.start()
        a.sendall(b"CONNECT example.com:443 HTTP/1.1\r\nHost: example.com\r\n\r\n")
        self.assertTrue(a.recv(100).startswith(b"HTTP/1.1 403"))
        t.join(5)
        a.close()

    def test_oversized_header_refused(self):
        a, b = socket.socketpair()
        t = threading.Thread(target=relay.handle, args=(b, ("127.0.0.1", 0)))
        t.start()
        a.sendall(b"CONNECT api.anthropic.com:443 HTTP/1.1\r\n" + b"X: " + b"a" * 9000)
        self.assertTrue(a.recv(100).startswith(b"HTTP/1.1 403"))
        t.join(5)
        a.close()


if __name__ == "__main__":
    unittest.main()
