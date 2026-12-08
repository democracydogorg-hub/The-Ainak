# The Ainak — central server

One live database for six branches, Head Office, the owner and the accountant.

```
server/
  app/db.py      schema (SQLite, money in paise, WAL)
  app/auth.py    logins, roles, shop isolation, audit
  app/main.py    33 endpoints (billing, stock, purchase, transfer, reports…)
  test_live.py   49 end-to-end checks (6 branches billing at once, retries, roles)
  stress.py      200 bills at once -> exact stock, unique invoice numbers
  Dockerfile · docker-compose.yml · ainak-server.service · backup.sh
```

## Run it

```bash
# Docker (recommended)
docker compose up -d
curl localhost:8000/health

# or plain Python
python3 -m venv .venv && .venv/bin/pip install -r requirements.txt
AINAK_DB=./data/theainak.db .venv/bin/uvicorn app.main:app --host 0.0.0.0 --port 8000
```

First call: `POST /auth/bootstrap` with the owner's email + password. Then create the staff logins
(`POST /users`). Set `AINAK_ALLOW_BOOTSTRAP=0` afterwards.

Interactive API docs: `/docs`.

## Test it

```bash
python3 test_live.py     # 49 checks, must print "49 passed, 0 failed"
python3 stress.py        # 200 concurrent bills, must print "STRESS OK"
```

## Rules baked in

* money + stock in one transaction; a retry (same `uuid`) never bills twice
* no overselling — the second bill is told what is left
* branch logins are filtered by `shop_id` in SQL, not by hiding buttons
* owner / HO / accountant see the whole chain; the accountant writes nothing
* owner + HO buy from suppliers; branches receive by transfer
* eye test / repair lines (`is_service`) never touch stock
* every write is in `audit_log` with user, device and time
