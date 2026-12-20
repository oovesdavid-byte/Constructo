#!/usr/bin/env bash
# Starts the Flask API and the Electron desktop app.  Requires MySQL (root / 1234 by default).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT/backend"

if [ ! -f .env ]; then
  KEY=$(python3 -c 'import secrets;print(secrets.token_hex(32))')
  printf 'SECRET_KEY=%s\nDATABASE_URI=mysql+pymysql://root:1234@127.0.0.1:3306/constructo_db\n' "$KEY" > .env
  echo "Created backend/.env"
fi

[ -d .venv ] || python3 -m venv .venv
# shellcheck disable=SC1091
source .venv/bin/activate
python -m pip install -q -r requirements.txt

python init_db.py            # exits with a clear message if MySQL is down

python app.py &
API_PID=$!
trap 'kill "$API_PID" 2>/dev/null || true' EXIT

echo -n "Waiting for the API"
for _ in $(seq 1 40); do
  if curl -fsS http://127.0.0.1:5001/api/health >/dev/null 2>&1; then echo " - up"; break; fi
  if ! kill -0 "$API_PID" 2>/dev/null; then echo; echo "The API stopped - see the error above."; exit 1; fi
  echo -n "."; sleep 0.5
done

cd "$ROOT/frontend"
[ -d node_modules ] || npm install
npm start
