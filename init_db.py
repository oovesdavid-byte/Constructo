import os, sys
sys.path.insert(0, os.path.dirname(__file__))
import pymysql
from dotenv import load_dotenv
load_dotenv()

def init():
    conn = pymysql.connect(
        host=os.getenv("DB_HOST","127.0.0.1"),
        port=int(os.getenv("DB_PORT",3306)),
        user=os.getenv("DB_USER","root"),
        password=os.getenv("DB_PASS","root"),
    )
    cur = conn.cursor()
    sql_path = os.path.join(os.path.dirname(__file__), "..", "database", "schema.sql")
    with open(sql_path, "r", encoding="utf-8") as f:
        sql = f.read()
    for stmt in sql.split(";"):
        stmt = stmt.strip()
        if not stmt or stmt.startswith("--"):
            continue
        try:
            cur.execute(stmt)
        except Exception as e:
            if "already exists" in str(e):
                continue
            print(f"  [skip] {e}")
    conn.commit()
    print("Database initialised successfully.")
    cur.close()
    conn.close()

if __name__ == "__main__":
    init()
