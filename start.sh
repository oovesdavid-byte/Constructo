#!/usr/bin/env bash
set -e
cd "$(dirname "$0")/backend"
if [ ! -f .env ]; then
  KEY=$(python3 -c 'import secrets;print(secrets.token_hex(32))')
  printf 'SECRET_KEY=%s\nDATABASE_URI=mysql+pymysql://root:1234@127.0.0.1:3306/constructo_db\nDB_HOST=127.0.0.1\nDB_PORT=3306\nDB_USER=root\nDB_PASS=1234\nDB_NAME=constructo_db\n' "$KEY" > .env
fi
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python init_db.py
python app.py &
trap "kill $!" EXIT
cd ../frontend
npm install
npm start
