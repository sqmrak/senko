from pathlib import Path
import ssl
import unittest


class SubscriptionRoots(unittest.TestCase):
    def test_isrg_roots(self):
        tls = Path(__file__).resolve().parents[1] / "senkotlsfix"
        context = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
        context.load_verify_locations(tls / "cacert.pem")
        roots = context.get_ca_certs(binary_form=True)
        for name in ("isrgrootx1.pem", "isrgrootx2.pem"):
            with self.subTest(name=name):
                pem = (tls / "roots" / name).read_text()
                self.assertTrue(ssl.PEM_cert_to_DER_cert(pem) in roots, name)


if __name__ == "__main__":
    unittest.main()
