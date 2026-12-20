import logging
import os
import secrets
from pathlib import Path

from dotenv import load_dotenv

# Always read backend/.env, no matter which folder the app is started from.
load_dotenv(Path(__file__).with_name(".env"))

_log = logging.getLogger("constructo.config")


def _secret_key() -> str:
    key = os.getenv("SECRET_KEY")
    if key:
        return key
    # No hard-coded fallback: a known default would let anyone forge login tokens.
    # A random key works for local dev, but everyone gets logged out on restart.
    _log.warning("SECRET_KEY is not set - using a random key for this run. "
                 "Add SECRET_KEY to backend/.env to keep logins across restarts.")
    return secrets.token_hex(32)


class Config:
    SECRET_KEY = _secret_key()
    SQLALCHEMY_DATABASE_URI = os.getenv(
        "DATABASE_URI",
        "mysql+pymysql://root:1234@127.0.0.1:3306/constructo_db",
    )
    SQLALCHEMY_ENGINE_OPTIONS = {"pool_pre_ping": True, "pool_recycle": 280}
    SQLALCHEMY_TRACK_MODIFICATIONS = False
    BCRYPT_ROUNDS = 12
    UPLOAD_FOLDER = os.path.join(os.path.dirname(__file__), "uploads")
    MAX_CONTENT_LENGTH = 16 * 1024 * 1024
    JSON_SORT_KEYS = False
