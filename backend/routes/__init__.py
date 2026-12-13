from flask import Flask
from .auth import auth_bp
from .firms import firms_bp
from .employees import employees_bp
from .sites import sites_bp
from .messages import messages_bp
from .salaries import salaries_bp
from .ai_chat import ai_bp
from .inbox import inbox_bp

def register_blueprints(app: Flask):
    app.register_blueprint(auth_bp, url_prefix="/api/auth")
    app.register_blueprint(firms_bp, url_prefix="/api/firms")
    app.register_blueprint(employees_bp, url_prefix="/api/employees")
    app.register_blueprint(sites_bp, url_prefix="/api/sites")
    app.register_blueprint(messages_bp, url_prefix="/api/messages")
    app.register_blueprint(salaries_bp, url_prefix="/api/salaries")
    app.register_blueprint(ai_bp, url_prefix="/api/ai")
    app.register_blueprint(inbox_bp, url_prefix="/api/inbox")
