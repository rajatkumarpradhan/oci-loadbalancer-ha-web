import json
import unittest

from fn.audit.lb_config_auditor import (
    audit_config,
    handle,
    normalize_backend_set,
    normalize_health_checker,
    validate_listener,
    validate_shape,
)

HC = {"port": 8080, "url_path": "/health", "interval_ms": 10000, "timeout_in_millis": 3000, "retries": 3}
BSET = {"name": "web", "policy": "ROUND_ROBIN", "health_checker": dict(HC)}
LISTENER = {"port": 443, "tls_protocols": ["TLSv1.2", "TLSv1.3"]}
SHAPE = {"min_mbps": 10, "max_mbps": 100}


class TestHealthChecker(unittest.TestCase):
    def test_good(self):
        hc = normalize_health_checker(dict(HC))
        self.assertEqual(hc["port"], 8080)

    def test_bad_port(self):
        with self.assertRaises(ValueError):
            normalize_health_checker({**HC, "port": 0})
        with self.assertRaises(ValueError):
            normalize_health_checker({**HC, "port": True})

    def test_timeout_must_be_below_interval(self):
        with self.assertRaises(ValueError):
            normalize_health_checker({**HC, "interval_ms": 3000, "timeout_in_millis": 3000})

    def test_retries_bounds(self):
        with self.assertRaises(ValueError):
            normalize_health_checker({**HC, "retries": 0})

    def test_non_dict(self):
        with self.assertRaises(ValueError):
            normalize_health_checker(["x"])


class TestBackendSet(unittest.TestCase):
    def test_good(self):
        bs = normalize_backend_set(dict(BSET))
        self.assertEqual(bs["policy"], "ROUND_ROBIN")

    def test_unknown_policy(self):
        with self.assertRaises(ValueError):
            normalize_backend_set({**BSET, "policy": "MAGIC"})

    def test_missing_name(self):
        with self.assertRaises(ValueError):
            normalize_backend_set({"policy": "ROUND_ROBIN"})


class TestListener(unittest.TestCase):
    def test_good(self):
        self.assertEqual(validate_listener(dict(LISTENER)), [])

    def test_tls11_rejected(self):
        self.assertTrue(validate_listener({"port": 443, "tls_protocols": ["TLSv1.1"]}))

    def test_https_without_protocols(self):
        self.assertTrue(validate_listener({"port": 443}))

    def test_http_listener_rejected(self):
        self.assertTrue(validate_listener({"port": 80}))

    def test_bad_port(self):
        self.assertTrue(validate_listener({"port": 70000}))


class TestShape(unittest.TestCase):
    def test_good(self):
        self.assertEqual(validate_shape(dict(SHAPE)), [])

    def test_floor(self):
        self.assertTrue(validate_shape({"min_mbps": 5, "max_mbps": 100}))

    def test_ceiling(self):
        self.assertTrue(validate_shape({"min_mbps": 10, "max_mbps": 9000}))

    def test_inverted(self):
        self.assertTrue(validate_shape({"min_mbps": 100, "max_mbps": 10}))

    def test_non_numeric(self):
        self.assertTrue(validate_shape({"min_mbps": "10", "max_mbps": 100}))


class TestAuditAndHandle(unittest.TestCase):
    def good_config(self):
        return {"shape": dict(SHAPE), "backend_sets": [dict(BSET)], "listeners": [dict(LISTENER)]}

    def test_good_config_passes(self):
        self.assertEqual(audit_config(self.good_config()), [])

    def test_missing_backend_sets(self):
        c = self.good_config()
        del c["backend_sets"]
        self.assertTrue(any("backend" in f for f in audit_config(c)))

    def test_missing_listeners(self):
        c = self.good_config()
        del c["listeners"]
        self.assertTrue(any("listener" in f for f in audit_config(c)))

    def test_handle_good(self):
        out = handle(json.dumps(self.good_config()))
        self.assertTrue(out["ok"])
        self.assertEqual(out["verdict"], "pass")
        self.assertEqual(out["backend_set_count"], 1)

    def test_handle_bad(self):
        c = self.good_config()
        c["listeners"] = [{"port": 80}]
        out = handle(json.dumps(c))
        self.assertTrue(out["ok"])
        self.assertEqual(out["verdict"], "fail")

    def test_handle_invalid_json(self):
        self.assertFalse(handle("{oops")["ok"])

    def test_handle_non_object(self):
        self.assertFalse(handle(json.dumps([1]))["ok"])


if __name__ == "__main__":
    unittest.main()
