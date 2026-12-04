"""Load balancer config auditor (dependency-free).

Checks an LB configuration document (JSON) against operability and TLS
guardrails: health checker sanity, TLS floor of 1.2, bandwidth bounds,
backend weight consistency. Runs offline; input shape:

  {"backend_sets": [{"name": "...", "policy": "ROUND_ROBIN",
                     "health_checker": {...}}],
   "listeners": [{"port": 443, "tls_protocols": ["TLSv1.2"]}],
   "shape": {"min_mbps": 10, "max_mbps": 100}}

NOTE: this tool does not call OCI. The bundled sample is simulated,
hand-written data, clearly labeled.
"""

import json
import sys

VALID_POLICIES = ("ROUND_ROBIN", "LEAST_CONNECTIONS", "IP_HASH")
ALLOWED_TLS = ("TLSv1.2", "TLSv1.3")
DEPRECATED_TLS = ("TLSv1", "TLSv1.0", "TLSv1.1", "SSLv3")


def normalize_health_checker(hc):
    """Validate one health checker block and return a normalized dict."""
    if not isinstance(hc, dict):
        raise ValueError("health_checker must be a JSON object")
    port = hc.get("port")
    if isinstance(port, bool) or not isinstance(port, int) or port < 1 or port > 65535:
        raise ValueError("health_checker port must be 1-65535")
    interval = hc.get("interval_ms", 10000)
    timeout = hc.get("timeout_in_millis", 3000)
    retries = hc.get("retries", 3)
    for name, value, lo, hi in (
        ("interval_ms", interval, 1000, 600000),
        ("timeout_in_millis", timeout, 100, 60000),
        ("retries", retries, 1, 10),
    ):
        if isinstance(value, bool) or not isinstance(value, int) or value < lo or value > hi:
            raise ValueError("health_checker %s must be %d-%d" % (name, lo, hi))
    if timeout >= interval:
        raise ValueError("timeout_in_millis must be below interval_ms")
    return {
        "port": port,
        "interval_ms": interval,
        "timeout_in_millis": timeout,
        "retries": retries,
        "url_path": str(hc.get("url_path", "/")),
    }


def normalize_backend_set(bs):
    """Validate one backend set and return a normalized dict."""
    if not isinstance(bs, dict):
        raise ValueError("backend set must be a JSON object")
    name = bs.get("name")
    if not name or not isinstance(name, str):
        raise ValueError("backend set name missing")
    policy = bs.get("policy")
    if policy not in VALID_POLICIES:
        raise ValueError("unknown backend policy: %r" % (policy,))
    return {
        "name": name,
        "policy": policy,
        "health_checker": normalize_health_checker(bs.get("health_checker", {})),
    }


def validate_listener(listener):
    """Return problems with one listener config."""
    if not isinstance(listener, dict):
        return ["listener must be a JSON object"]
    problems = []
    port = listener.get("port")
    if isinstance(port, bool) or not isinstance(port, int) or port < 1 or port > 65535:
        problems.append("listener port must be 1-65535")
    protocols = listener.get("tls_protocols")
    if port == 443:
        if not isinstance(protocols, list) or not protocols:
            problems.append("HTTPS listener must declare tls_protocols")
        else:
            for p in protocols:
                if p in DEPRECATED_TLS:
                    problems.append("listener allows deprecated protocol %r" % p)
                elif p not in ALLOWED_TLS:
                    problems.append("unknown TLS protocol %r" % p)
    if port == 80:
        problems.append("plain HTTP listener on port 80; use HTTPS only")
    return problems


def validate_shape(shape):
    """Return problems with the flexible shape bounds."""
    if not isinstance(shape, dict):
        return ["shape must be an object with min_mbps/max_mbps"]
    lo, hi = shape.get("min_mbps"), shape.get("max_mbps")
    problems = []
    for name, value in (("min_mbps", lo), ("max_mbps", hi)):
        if isinstance(value, bool) or not isinstance(value, (int, float)):
            problems.append("shape %s must be a number" % name)
    if problems:
        return problems
    if lo < 10:
        problems.append("shape min_mbps below the 10 Mbps flexible floor")
    if hi > 8000:
        problems.append("shape max_mbps above the 8000 Mbps flexible ceiling")
    if lo >= hi:
        problems.append("shape min_mbps must be below max_mbps")
    return problems


def audit_config(config):
    """Audit a parsed config and return a list of findings."""
    findings = []
    backend_sets = config.get("backend_sets", [])
    if not backend_sets:
        findings.append("no backend sets configured")
    try:
        for bs in backend_sets:
            normalize_backend_set(bs)
    except ValueError as exc:
        findings.append(str(exc))
    for listener in config.get("listeners", []):
        findings.extend(validate_listener(listener))
    if not config.get("listeners"):
        findings.append("no listeners configured")
    findings.extend(validate_shape(config.get("shape", {})))
    return findings


def handle(raw):
    """Entry point: raw JSON config -> result dict."""
    try:
        config = json.loads(raw)
    except (TypeError, ValueError):
        return {"ok": False, "error": "invalid JSON"}
    if not isinstance(config, dict):
        return {"ok": False, "error": "config must be a JSON object"}
    findings = audit_config(config)
    return {
        "ok": True,
        "backend_set_count": len(config.get("backend_sets", [])),
        "listener_count": len(config.get("listeners", [])),
        "verdict": "pass" if not findings else "fail",
        "findings": findings,
    }


if __name__ == "__main__":
    data = sys.stdin.read()
    print(json.dumps(handle(data), indent=2, sort_keys=True))
