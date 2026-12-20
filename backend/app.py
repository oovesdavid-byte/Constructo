import logging
import os

from flask import Flask, jsonify
from flask_cors import CORS
from sqlalchemy.exc import IntegrityError, OperationalError
from werkzeug.exceptions import HTTPException

from config import Config
from models import db
from routes import register_blueprints

logging.basicConfig(level=logging.INFO,
                    format="%(asctime)s %(levelname)s %(name)s: %(message)s")
log = logging.getLogger("constructo")


def _register_error_handlers(app: Flask) -> None:
    """Always answer with JSON - the frontend calls JSON.parse() on every reply."""

    @app.errorhandler(HTTPException)
    def http_error(e):
        return jsonify(error=e.description or e.name), e.code

    @app.errorhandler(KeyError)
    def missing_field(e):
        return jsonify(error=f"Missing field: {e.args[0] if e.args else '?'}"), 400

    @app.errorhandler(ValueError)
    def bad_value(e):
        return jsonify(error=str(e) or "Invalid value"), 400

    @app.errorhandler(IntegrityError)
    def conflict(e):
        db.session.rollback()
        log.warning("integrity error: %s", e.orig)
        return jsonify(error="That record conflicts with existing data "
                             "(duplicate value or it is still in use)."), 409

    @app.errorhandler(OperationalError)
    def db_down(e):
        db.session.rollback()
        log.error("database error: %s", e.orig)
        return jsonify(error="Database unavailable. Is MySQL running?"), 503

    @app.errorhandler(Exception)
    def unexpected(e):
        db.session.rollback()
        log.exception("unhandled error")
        return jsonify(error="Internal server error"), 500


def create_app() -> Flask:
    app = Flask(__name__)
    app.config.from_object(Config)
    db.init_app(app)
    # Token auth in a header (no cookies), so a wildcard origin is safe here and is
    # needed because the Electron app loads from file://
    CORS(app, resources={r"/api/*": {"origins": "*"}})
    _register_error_handlers(app)
    register_blueprints(app)

    @app.route("/api/health")
    def health():
        return jsonify(status="ok", app="Constructo", version="1.0.0")

    with app.app_context():
        try:
            db.create_all()
        except OperationalError as e:
            raise SystemExit(
                "\nCannot connect to the database.\n"
                "  - Is MySQL running?  (brew services start mysql)\n"
                "  - Check DATABASE_URI in backend/.env\n"
                f"  - Details: {e.orig}\n"
            )
    return app


app = create_app()

if __name__ == "__main__":
    app.run(host="127.0.0.1", port=int(os.getenv("PORT", "5001")), debug=False)
