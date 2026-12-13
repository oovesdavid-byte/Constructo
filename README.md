# Constructo

Construction company management: Electron desktop app, Flask API, MySQL.

## Run on macOS
1. Install Python 3.10+, Node.js and MySQL 8+, and start MySQL.
2. The app expects the MySQL `root` password to be `1234` (see `backend/.env`).
3. In Terminal: `cd /Users/david/Constructo/constructo && bash start.sh`

The API runs on http://127.0.0.1:5001.

## Not built yet
- Employee dashboard (employees can register and sign in only)
- Screen for reading messages received from other firms
- White theme (the setting is saved but has no effect)
