"""Create the MySQL database and tables from database/schema.sql.

Uses the same DATABASE_URI as the app (backend/.env), so the two can never disagree.
Safe to run repeatedly.
"""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(__file__))

import pymysql
from sqlalchemy.engine import make_url

from config import Config


def _statements(sql: str):
    sql = "\n".join(l for l in sql.splitlines() if not l.strip().startswith("--"))
    for stmt in sql.split(";"):
        stmt = stmt.strip()
        if stmt:
            yield stmt


def init() -> None:
    url = make_url(Config.SQLALCHEMY_DATABASE_URI)
    if not url.drivername.startswith("mysql"):
        print(f"DATABASE_URI uses {url.drivername!r}, not MySQL - nothing to initialise "
              "(the app creates its tables itself).")
        return
    db_name = url.database or "constructo_db"
    if not re.fullmatch(r"\w+", db_name):
        sys.exit(f"Unsafe database name: {db_name!r}")

    try:
        conn = pymysql.connect(host=url.host or "127.0.0.1", port=url.port or 3306,
                               user=url.username or "root", password=url.password or "",
                               charset="utf8mb4", autocommit=True)
    except pymysql.err.OperationalError as e:
        sys.exit(f"\nCannot connect to MySQL: {e}\n"
                 "  - Is it running?   brew services start mysql\n"
                 "  - Are the user/password in DATABASE_URI (backend/.env) correct?\n")

    schema = os.path.join(os.path.dirname(__file__), "..", "database", "schema.sql")
    with open(schema, "r", encoding="utf-8") as f:
        statements = list(_statements(f.read()))

    with conn, conn.cursor() as cur:
        cur.execute(f"CREATE DATABASE IF NOT EXISTS `{db_name}` "
                    "CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci")
        cur.execute(f"USE `{db_name}`")
        for stmt in statements:
            # the schema file hard-codes the database name; we use the one from DATABASE_URI
            if re.match(r"(CREATE\s+DATABASE|USE)\b", stmt, re.I):
                continue
            try:
                cur.execute(stmt)
            except pymysql.err.Error as e:
                if "already exists" in str(e):
                    continue
                sys.exit(f"Schema error: {e}\n  in statement: {stmt[:120]}...")
    print(f"Database '{db_name}' is ready.")


if __name__ == "__main__":
    init()
