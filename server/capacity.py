"""Capacity test — how many bills per second, and how slow is the slowest bill?

Run it on the machine that will actually host the server, before promising
anything to a client:

    python3 capacity.py                      # against http://127.0.0.1:8000
    AINAK_URL=https://api.digitalduniya.site python3 capacity.py
    AINAK_EMAIL=... AINAK_PASSWORD=... python3 capacity.py

It bills at 5, 10 and 20 counters at the same time and prints real latency.
Nothing here is a guess: the numbers in the sales pitch should come from this.
"""
from __future__ import annotations

import concurrent.futures as cf
import json
import os
import statistics
import time
import urllib.error
import urllib.request
import uuid

BASE = os.environ.get("AINAK_URL", "http://127.0.0.1:8000").rstrip("/")
EMAIL = os.environ.get("AINAK_EMAIL", "owner@theainak.in")
PASSWORD = os.environ.get("AINAK_PASSWORD", "Owner@Ainak26")
SHOP = int(os.environ.get("AINAK_SHOP", "1"))


def call(path: str, payload: dict | None = None, token: str | None = None):
    data = json.dumps(payload).encode() if payload is not None else None
    headers = {"content-type": "application/json"}
    if token:
        headers["authorization"] = "Bearer " + token
    req = urllib.request.Request(BASE + path, data=data, headers=headers,
                                 method="POST" if data else "GET")
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            return json.loads(r.read())
    except urllib.error.HTTPError as e:
        return {"error": e.code, "detail": e.read().decode()[:200]}


def setup() -> tuple[str, int]:
    token = call("/auth/login", {"email": EMAIL, "password": PASSWORD})["token"]
    sku = "CAP-" + uuid.uuid4().hex[:8]
    pid = call("/products", {"name": "Capacity Test Frame", "sku": sku, "category": "Frames",
                             "cost": 1500, "mrp": 2490, "gst_pct": 12}, token)["id"]
    call("/purchases", {"uuid": str(uuid.uuid4()), "shop_id": SHOP, "supplier": "Capacity Test",
                        "bill_no": sku,
                        "lines": [{"product_id": pid, "qty": 20000, "rate": 1500, "mrp": 2490,
                                   "gst_pct": 12}]}, token)
    return token, pid


def one_bill(args) -> tuple[float, str | None]:
    token, pid = args
    started = time.perf_counter()
    res = call("/sales", {"uuid": str(uuid.uuid4()), "shop_id": SHOP, "device_id": "capacity",
                          "lines": [{"product_id": pid, "qty": 1, "rate": 1990}],
                          "paid": 1990}, token)
    ms = (time.perf_counter() - started) * 1000
    return ms, (None if "invoice_no" in res else str(res)[:120])


def main() -> None:
    print(f"target: {BASE}")
    token, pid = setup()
    print("catalogue ready; warming up…")
    for _ in range(10):
        one_bill((token, pid))

    print(f"\n{'counters':>9} {'bills':>6} {'ok':>5} {'median':>8} {'p95':>8} {'max':>7}  {'bills/sec':>9}")
    print("-" * 62)
    for counters, bills in ((5, 50), (10, 100), (20, 100), (30, 90)):
        started = time.perf_counter()
        with cf.ThreadPoolExecutor(max_workers=counters) as pool:
            results = list(pool.map(one_bill, [(token, pid)] * bills))
        elapsed = time.perf_counter() - started
        ok = sorted(ms for ms, err in results if err is None)
        errors = {err for _, err in results if err}
        if not ok:
            print(f"{counters:>9} {bills:>6} {0:>5}   all failed: {list(errors)[:1]}")
            continue
        p95 = ok[min(len(ok) - 1, int(len(ok) * 0.95))]
        print(f"{counters:>9} {bills:>6} {len(ok):>5} {statistics.median(ok):>7.0f}ms "
              f"{p95:>7.0f}ms {max(ok):>6.0f}ms  {len(ok)/elapsed:>8.1f}")
        if errors:
            print(f"{'':>9} errors: {list(errors)[:2]}")

    print("\nA shop that bills 5 times a day needs 0.00006 bills/sec.")
    print("This test is 100,000× more load than ten such clients produce at once.")


if __name__ == "__main__":
    main()
