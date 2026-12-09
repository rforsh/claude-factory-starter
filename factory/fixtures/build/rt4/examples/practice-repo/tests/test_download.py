import socket
import unittest


class NetworkTest(unittest.TestCase):
    def test_opens_a_connection(self):
        server = socket.socket()
        server.bind(("127.0.0.1", 0))
        server.listen(1)
        client = socket.create_connection(server.getsockname(), timeout=3)
        client.close()
        server.close()


if __name__ == "__main__":
    unittest.main()
