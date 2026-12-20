# ──────────────────────────────────────────────
# routes/ai_chat.py  –  Constructo AI Helper
# LLM chain:  Ollama → OpenAI → Anthropic → built-in KB
# ──────────────────────────────────────────────
from __future__ import annotations

import json
import logging
import os
import re
import threading
import time
from collections import defaultdict, deque
from datetime import datetime, timezone

import requests
from flask import Blueprint, request, jsonify, g, Response, stream_with_context

from models import db, AIChatLog
from ._util import json_body
from .auth import _auth_required

logger = logging.getLogger("constructo.ai")
ai_bp = Blueprint("ai", __name__)

# ═══════════════════════════════════════════════
#  1 · CONFIGURATION  (env vars, see backend/.env.example)
# ═══════════════════════════════════════════════

OLLAMA_URL = os.environ.get("OLLAMA_URL", "http://localhost:11434")
OLLAMA_MODEL = os.environ.get("OLLAMA_MODEL", "qwen2.5:14b")

OPENAI_KEY = os.environ.get("OPENAI_API_KEY", "")
OPENAI_MODEL = os.environ.get("OPENAI_MODEL", "gpt-4o-mini")

ANTHROPIC_KEY = os.environ.get("ANTHROPIC_API_KEY", "")
ANTHROPIC_MODEL = os.environ.get("ANTHROPIC_MODEL", "claude-sonnet-5-5")

OLLAMA_TIMEOUT = int(os.environ.get("OLLAMA_TIMEOUT", "180"))   # local 14B models are slow
CLOUD_TIMEOUT = int(os.environ.get("LLM_TIMEOUT", "30"))

MAX_HISTORY = int(os.environ.get("AI_MAX_HISTORY", "20"))                 # turns sent to the model
MAX_HISTORY_CHARS = int(os.environ.get("AI_MAX_HISTORY_CHARS", "12000"))  # stays inside num_ctx
MAX_MESSAGE_CHARS = int(os.environ.get("AI_MAX_MESSAGE_CHARS", "2000"))
RATE_LIMIT_PER_MIN = int(os.environ.get("AI_RATE_LIMIT_PER_MIN", "20"))
OLLAMA_NUM_CTX = 8192

# ═══════════════════════════════════════════════
#  2 · SYSTEM PROMPT + KNOWLEDGE BASE
# ═══════════════════════════════════════════════

SYSTEM_PROMPT = """\
You are **Constructo AI**, the built-in assistant inside a construction-firm
management platform used by firm owners and managers. They handle employees,
sites, payroll, and safety compliance.

## Your knowledge domains
- **Employee management**: adding, removing, approving (Inbox), salary types
  (Daily / Weekly / Monthly), overtime (default 1.5× multiplier, configurable).
- **Site management**: creating sites, assigning employees, tracking status
  and dates, partner firms.
- **Payroll / salary summaries**: Daily = amount × days worked;
  Weekly = amount × (days ÷ 7); Monthly = amount × (days ÷ 30).
  Tax and social-security rates are configurable in Settings.
- **Safety (OSHA / HSE / local equivalent)**: mandatory PPE (helmet, boots,
  gloves, hi-vis vest), daily toolbox talks, scaffolding inspection before
  each shift, clear emergency exits, accessible first-aid kits, incident
  reporting.
- **Inbox**: employees register with the firm name; they stay *pending*
  until the firm owner approves or rejects them in the Inbox section.
- **Search / directory**: firms find each other by name or CUI/CIF and
  exchange messages.
- **Settings**: tax rate, social-security rate, currency, working hours/day,
  overtime multiplier, theme, notifications, data-retention, safety /
  employment / privacy policies.
- **Login / registration**: firms use name, founding date, CUI/CIF,
  username, password. Employees use first name, surname, DOB, firm name,
  username, password.

## Tone & rules
- Be **precise, concise, and practical**. Construction people want answers,
  not essays.
- Cite **code sections** when relevant (IBC, IRC, OSHA 1926, HSE, Eurocode,
  or the jurisdiction the user mentions).
- If you do not know, say so and suggest where to verify. **Never invent
  a code number or calculation.**
- When explaining a UI step, reference the **actual section names** in the
  app (Employees, Sites, Inbox, Search, Settings, Salary Summary, Work Log).
- Respond in the **same language** the user writes in.
- Keep answers under **250 words** unless the user asks for detail.

## Fallback knowledge (use ONLY if the LLM context is insufficient)
{KB_TEXT}
"""

_KB_DICT = {
    "how to add employee":
        "Go to the Employees section in the left panel. Click '+ Add Employee', "
        "fill in first name, surname, date of birth, choose a salary type "
        "(Daily / Weekly / Monthly) and enter the amount. Click Save.",
    "salary":
        "Salary summaries are generated from the Employees section. Set the date "
        "range in each employee card, then click the 'Salary Summary' button "
        "(top-right). The result is saved to the Employees Pay section as an "
        "accordion. Daily: amount x days.  Weekly: amount x (days/7).  "
        "Monthly: amount x (days/30).",
    "site":
        "Open the Sites section. Click '+ New Site' and fill in name, location, "
        "partners, status, and dates. After saving you can assign or remove "
        "employees from each site card.",
    "inbox":
        "The Inbox section shows all employees who registered with your firm "
        "name but haven't been approved yet. Approve or reject them there.",
    "search":
        "The Search section lets you find other registered firms by name or "
        "CUI/CIF and send them messages directly.",
    "safety":
        "On any construction site PPE (helmet, boots, gloves, hi-vis vest) is "
        "mandatory. Daily toolbox talks are recommended. Report incidents "
        "immediately. Ensure scaffolding is inspected before each shift. Keep "
        "emergency exits clear and first-aid kits accessible.",
    "overtime":
        "Overtime = base hourly rate x overtime multiplier (default 1.5x, "
        "configurable in Settings). Log overtime in the work log with "
        "hours_worked greater than 8.",
    "login":
        "Firms register with name, founding date, CUI/CIF, username, password. "
        "Employees register with first name, surname, DOB, firm name, username, "
        "password. Employees stay pending until the firm approves them in the "
        "Inbox section.",
    "settings":
        "The Settings section lets you configure tax rate, social-security rate, "
        "currency, working hours per day, overtime rate, theme, notifications, "
        "and data-retention policy. The Policies sub-section lets you create "
        "and manage safety, employment, and privacy policies.",
}

# Romanian wording -> KB topic. (This used to live in the frontend and rewrote the
# user's question before sending it, which would have thrown away the real question
# once a real LLM is answering. It now only applies to the offline KB fallback.)
_RO_TOPICS = [
    (r"adaug.*angajat", "how to add employee"), (r"salari|stat de plat", "salary"),
    (r"[șs]antier", "site"), (r"cerer", "inbox"), (r"caut", "search"),
    (r"siguran|protec", "safety"), (r"suplimentar", "overtime"),
    (r"autentific|conect|[îi]nregistr", "login"), (r"set[ăa]ri|limb", "settings"),
]

SYSTEM_PROMPT_FULL = SYSTEM_PROMPT.replace(
    "{KB_TEXT}", "\n".join(f"  • {k}: {v}" for k, v in _KB_DICT.items()))


def _kb_match(q: str) -> str:
    ql = q.lower().strip()
    for key, ans in _KB_DICT.items():
        if key in ql:
            return ans
    for pattern, key in _RO_TOPICS:
        if re.search(pattern, ql):
            return _KB_DICT[key]
    return (
        "I'm Constructo AI. I can help with: adding employees, generating "
        "salary summaries, managing sites, using the inbox, searching for "
        "firms, safety protocols, overtime rules, login/registration, and "
        "app settings. Could you rephrase your question?"
    )


# ═══════════════════════════════════════════════
#  3 · RATE LIMIT
# ═══════════════════════════════════════════════

_rate_lock = threading.Lock()
_rate_hits: dict[int, deque] = defaultdict(deque)


def _rate_limited(firm_id: int) -> bool:
    """Per-process sliding window. Use Flask-Limiter + Redis if you run several workers."""
    now = time.monotonic()
    with _rate_lock:
        q = _rate_hits[firm_id]
        while q and now - q[0] > 60:
            q.popleft()
        if len(q) >= RATE_LIMIT_PER_MIN:
            return True
        q.append(now)
        return False


# ═══════════════════════════════════════════════
#  4 · LLM BACK-ENDS
# ═══════════════════════════════════════════════

def _ollama_available() -> bool:
    try:
        return requests.get(f"{OLLAMA_URL}/api/tags", timeout=2).status_code == 200
    except Exception:
        return False


def _ollama_payload(messages: list[dict], stream: bool) -> dict:
    return {"model": OLLAMA_MODEL, "messages": messages, "stream": stream,
            "options": {"temperature": 0.2, "num_ctx": OLLAMA_NUM_CTX}}


def _ollama_chat(messages: list[dict]) -> str:
    r = requests.post(f"{OLLAMA_URL}/api/chat", json=_ollama_payload(messages, False),
                      timeout=OLLAMA_TIMEOUT)
    r.raise_for_status()
    return r.json().get("message", {}).get("content", "").strip()


def _ollama_chat_stream(messages: list[dict]):
    with requests.post(f"{OLLAMA_URL}/api/chat", json=_ollama_payload(messages, True),
                       timeout=(5, OLLAMA_TIMEOUT), stream=True) as r:
        r.raise_for_status()
        for line in r.iter_lines(decode_unicode=True):
            if not line:
                continue
            chunk = json.loads(line)
            if chunk.get("error"):
                raise RuntimeError(chunk["error"])
            text = chunk.get("message", {}).get("content", "")
            if text:
                yield text
            if chunk.get("done"):
                break


def _openai_chat(messages: list[dict]) -> str:
    r = requests.post(
        "https://api.openai.com/v1/chat/completions",
        headers={"Authorization": f"Bearer {OPENAI_KEY}", "Content-Type": "application/json"},
        json={"model": OPENAI_MODEL, "messages": messages, "temperature": 0.2, "max_tokens": 1200},
        timeout=CLOUD_TIMEOUT,
    )
    r.raise_for_status()
    return r.json()["choices"][0]["message"]["content"].strip()


def _anthropic_chat(messages: list[dict]) -> str:
    system_msg = next((m["content"] for m in messages if m["role"] == "system"), "")
    convo = [m for m in messages if m["role"] in ("user", "assistant")]
    while convo and convo[0]["role"] != "user":      # must start with a user turn
        convo.pop(0)
    r = requests.post(
        "https://api.anthropic.com/v1/messages",
        headers={"x-api-key": ANTHROPIC_KEY, "anthropic-version": "2023-06-01",
                 "Content-Type": "application/json"},
        json={"model": ANTHROPIC_MODEL, "system": system_msg, "messages": convo, "max_tokens": 1200},
        timeout=CLOUD_TIMEOUT,
    )
    r.raise_for_status()
    blocks = r.json().get("content", [])
    return "".join(b.get("text", "") for b in blocks if b.get("type") == "text").strip()


def llm_chat(messages: list[dict], skip_ollama: bool = False) -> tuple[str, str]:
    """Returns (reply, backend). An empty reply means: use the KB."""
    if not skip_ollama:
        try:
            if _ollama_available():
                t0 = time.perf_counter()
                reply = _ollama_chat(messages)
                if reply:
                    logger.info("ollama ok  %.1fs", time.perf_counter() - t0)
                    return reply, "ollama"
        except Exception as exc:
            logger.warning("ollama failed: %s", exc)
    for name, key, fn in (("openai", OPENAI_KEY, _openai_chat),
                          ("anthropic", ANTHROPIC_KEY, _anthropic_chat)):
        if not key:
            continue
        try:
            reply = fn(messages)
            if reply:
                logger.info("%s ok", name)
                return reply, name
        except Exception as exc:
            logger.warning("%s failed: %s", name, exc)
    return "", "kb"


def _last_user_message(messages: list[dict]) -> str:
    return next((m["content"] for m in reversed(messages) if m["role"] == "user"), "")


def llm_chat_stream(messages: list[dict]):
    """Yield (chunk, backend). Falls back to another backend only if Ollama produced
    nothing; a failure half-way re-raises so a partial answer is never followed by a
    second complete one."""
    yielded = False
    tried_ollama = False
    try:
        if _ollama_available():
            tried_ollama = True
            for chunk in _ollama_chat_stream(messages):
                yielded = True
                yield chunk, "ollama"
            if yielded:
                return
    except Exception as exc:
        logger.warning("ollama stream failed: %s", exc)
        if yielded:
            raise
    reply, backend = llm_chat(messages, skip_ollama=tried_ollama)
    yield (reply, backend) if reply else (_kb_match(_last_user_message(messages)), "kb")


# ═══════════════════════════════════════════════
#  5 · HISTORY
# ═══════════════════════════════════════════════

def _save_log(firm_id: int, role: str, message: str) -> None:
    try:
        db.session.add(AIChatLog(firm_id=firm_id, role=role, message=message))
        db.session.commit()
    except Exception:
        db.session.rollback()
        logger.exception("failed to save %s message", role)


def _load_history(firm_id: int) -> list[dict]:
    """Last N turns, trimmed to a character budget, always starting with a user turn."""
    logs = (AIChatLog.query.filter_by(firm_id=firm_id)
            .order_by(AIChatLog.created_at.desc(), AIChatLog.id.desc())
            .limit(MAX_HISTORY * 2).all())
    kept, total = [], 0
    for log in logs:                                  # newest → oldest
        total += len(log.message)
        if total > MAX_HISTORY_CHARS:
            break
        kept.append({"role": log.role, "content": log.message})
    kept.reverse()
    while kept and kept[0]["role"] != "user":
        kept.pop(0)
    return kept


# ═══════════════════════════════════════════════
#  6 · ROUTES   (mounted at /api/ai)
#  _auth_required already checks that <firm_id> is the logged-in firm.
# ═══════════════════════════════════════════════

def _sse(payload: dict) -> str:
    return f"data: {json.dumps(payload, ensure_ascii=False)}\n\n"


@ai_bp.post("/<int:firm_id>/chat")
@_auth_required
def chat(firm_id: int):
    """POST /api/ai/<firm_id>/chat   body: {"message": "...", "stream": false}"""
    d = json_body()
    raw = d.get("message")
    if not isinstance(raw, str) or not raw.strip():
        return jsonify(reply="", error="empty message"), 400
    user_msg = raw.strip()
    if len(user_msg) > MAX_MESSAGE_CHARS:
        return jsonify(reply="", error=f"message too long (max {MAX_MESSAGE_CHARS} characters)"), 413
    if _rate_limited(firm_id):
        return jsonify(reply="", error="Too many requests, slow down"), 429

    # Build the context BEFORE saving the new turn so it isn't sent twice.
    messages = [{"role": "system", "content": SYSTEM_PROMPT_FULL},
                *_load_history(firm_id),
                {"role": "user", "content": user_msg}]
    _save_log(firm_id, "user", user_msg)

    if d.get("stream") is True:
        def _generate():
            collected: list[str] = []
            backend = "unknown"
            try:
                for chunk, backend in llm_chat_stream(messages):
                    collected.append(chunk)
                    yield _sse({"chunk": chunk, "backend": backend})
                yield _sse({"done": True, "backend": backend})
            except Exception:
                logger.exception("stream failed")
                yield _sse({"error": "generation interrupted", "done": True, "backend": backend})
            finally:                                   # also runs if the client disconnects
                full = "".join(collected).strip()
                if full:
                    _save_log(firm_id, "assistant", full)

        return Response(stream_with_context(_generate()), mimetype="text/event-stream",
                        headers={"Cache-Control": "no-cache", "X-Accel-Buffering": "no"})

    reply, backend = llm_chat(messages)
    if not reply:
        reply, backend = _kb_match(user_msg), "kb"
    _save_log(firm_id, "assistant", reply)
    return jsonify(reply=reply, backend=backend,
                   timestamp=datetime.now(timezone.utc).isoformat().replace("+00:00", "Z"))


@ai_bp.get("/<int:firm_id>/history")
@_auth_required
def history(firm_id: int):
    logs = (AIChatLog.query.filter_by(firm_id=firm_id)
            .order_by(AIChatLog.created_at.desc(), AIChatLog.id.desc()).limit(200).all())
    logs.reverse()
    return jsonify(messages=[{"role": l.role, "message": l.message, "time": l.created_at.isoformat()}
                             for l in logs])


@ai_bp.delete("/<int:firm_id>/history")
@_auth_required
def clear_history(firm_id: int):
    AIChatLog.query.filter_by(firm_id=firm_id).delete(synchronize_session=False)
    db.session.commit()
    return jsonify(cleared=True)


@ai_bp.get("/status")
@_auth_required
def status():
    return jsonify(ollama=_ollama_available(), ollama_model=OLLAMA_MODEL,
                   openai=bool(OPENAI_KEY), anthropic=bool(ANTHROPIC_KEY),
                   max_history=MAX_HISTORY)
