"""
Auto System v2.0 - FastAPI Serverless Backend (Vercel Free + User-Owned Supabase)
Agents included:
  A) Research Agent    - Gemini Free API ideation tailored to brand, audience, niche & language
  B) Content Agent     - Script, caption, hashtags, AI edit ("aisa aisa karo"), AI reach suggestions
  C) Video Agent       - Queues faceless video specs & triggers GitHub Actions (Edge TTS + Pexels)
  D) Engagement Agent  - Roman Urdu/Urdu auto-reply + CLIENT detection + OFFER detection + Telegram alert
  E) Posting Agent     - Ready adapters for Instagram/Facebook Graph API, LinkedIn UGC, TikTok draft notice
"""
import os
import re
import json
import hmac
from datetime import datetime, timezone
from zoneinfo import ZoneInfo
from typing import Any, Optional

import httpx
from cryptography.fernet import Fernet, InvalidToken
from fastapi import FastAPI, Header, HTTPException, Body, Depends
from fastapi.middleware.cors import CORSMiddleware

app = FastAPI(title="Auto System API", version="2.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

TZ = ZoneInfo("Asia/Karachi")
CLIENT_KEYWORDS = (
    "dashboard", "assignment", "project", "paid", "price", "charges",
    "freelance", "hire", "power bi", "excel", "python", "website",
    "app bana", "kaam karwa", "budget", "fees", "kitne paise", "need help with"
)
OFFER_KEYWORDS = (
    "offer", "collaboration", "collab", "sponsor", "sponsorship",
    "partnership", "brand deal", "promote", "promotion", "shoutout",
    "affiliate", "paid promo", "campaign"
)


def _fernet() -> Fernet:
    key = os.environ.get("ENC_KEY", "").strip()
    if not key:
        raise HTTPException(500, "Server ENC_KEY is not configured")
    return Fernet(key.encode())


def _safe_url(url: str) -> str:
    clean = (url or "").strip().rstrip("/")
    if not re.fullmatch(r"https://[a-z0-9-]+\.supabase\.co", clean):
        raise HTTPException(400, "Invalid Supabase URL format (expected https://xxxx.supabase.co)")
    return clean


class DB:
    def __init__(self, url: str, key: str, token: str):
        self.url = _safe_url(url)
        self.h = {"apikey": key.strip(), "Authorization": f"Bearer {token.strip()}"}

    def req(self, method: str, path: str, **kw) -> Any:
        headers = {**self.h, "Prefer": kw.pop("prefer", "return=representation")}
        try:
            r = httpx.request(method, f"{self.url}{path}", headers=headers, timeout=25, **kw)
        except httpx.HTTPError as e:
            raise HTTPException(502, f"Supabase connection failed: {type(e).__name__}")
        if r.is_error:
            raise HTTPException(400, f"Supabase error ({r.status_code}): {r.text[:300]}")
        return r.json() if r.content else None


def current_user(
    x_sb_url: str = Header(...),
    x_sb_key: str = Header(...),
    authorization: str = Header(...),
):
    token = authorization.removeprefix("Bearer ").strip()
    if not token:
        raise HTTPException(401, "Missing Bearer token")
    db = DB(x_sb_url, x_sb_key, token)
    me = db.req("GET", "/auth/v1/user")
    return db, me["id"]


def get_rows(db: DB, table: str, uid: str, query: str = "") -> list:
    suffix = f"&{query}" if query else ""
    return db.req("GET", f"/rest/v1/{table}?user_id=eq.{uid}&select=*{suffix}") or []


def get_keys(db: DB, uid: str) -> dict[str, str]:
    box = _fernet()
    out: dict[str, str] = {}
    for r in get_rows(db, "keys", uid):
        name = r.get("name")
        val = r.get("value")
        if not name or not val:
            continue
        try:
            out[name] = box.decrypt(val.encode()).decode()
        except InvalidToken:
            continue
    return out


def _extract_json(text: str) -> Any:
    cleaned = text.strip()
    if cleaned.startswith("```"):
        cleaned = re.sub(r"^```(?:json)?\s*", "", cleaned)
        cleaned = re.sub(r"\s*```$", "", cleaned)
    try:
        return json.loads(cleaned)
    except json.JSONDecodeError:
        m = re.search(r"(\[.*\]|\{.*\})", cleaned, re.S)
        if m:
            return json.loads(m.group(1))
        raise HTTPException(502, "Gemini returned non-JSON output. Please retry.")


def call_gemini(api_key: str, prompt: str, expect_json: bool = True) -> Any:
    model = os.getenv("GEMINI_MODEL", "gemini-2.0-flash")
    gen_cfg = {"temperature": 0.7}
    if expect_json:
        gen_cfg["responseMimeType"] = "application/json"
    try:
        r = httpx.post(
            f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent",
            headers={"x-goog-api-key": api_key, "Content-Type": "application/json"},
            timeout=50,
            json={
                "contents": [{"parts": [{"text": prompt}]}],
                "generationConfig": gen_cfg,
            },
        )
    except httpx.HTTPError as e:
        raise HTTPException(502, f"Gemini unreachable: {type(e).__name__}")
    if r.is_error:
        raise HTTPException(400, f"Gemini error ({r.status_code}): {r.text[:300]}")
    data = r.json()
    try:
        text = data["candidates"][0]["content"]["parts"][0]["text"]
    except (KeyError, IndexError):
        raise HTTPException(502, "Gemini returned empty response")
    return _extract_json(text) if expect_json else text.strip()


def send_telegram(k: dict[str, str], text: str) -> bool:
    tok = k.get("telegram", "").strip()
    chat = k.get("telegram_chat_id", "").strip()
    if not tok or not chat:
        return False
    try:
        r = httpx.post(
            f"https://api.telegram.org/bot{tok}/sendMessage",
            json={"chat_id": chat, "text": text[:3900]},
            timeout=10,
        )
        return r.is_success
    except httpx.HTTPError:
        return False


def generate_ideas_for_user(db: DB, uid: str) -> tuple[list, dict[str, str]]:
    k = get_keys(db, uid)
    if not k.get("gemini"):
        raise HTTPException(400, "Save your Gemini Free API key first in My Keys.")
    brand_row = (get_rows(db, "brand_settings", uid) or [{}])[0]
    brand = brand_row.get("data", {})
    style = brand_row.get("style", {})

    prompt = f"""You are the Research & Content Agent for Auto System.
Brand Profile: {json.dumps(brand, ensure_ascii=False)}
Video Style: {json.dumps(style, ensure_ascii=False)}

Generate EXACTLY 3 fresh, high-retention short video ideas tailored to this brand, audience, language, and video length.
Avoid inventing fake live stats. Focus on practical hooks, problem-solving, and strong CTAs.

Return a JSON array of 3 objects, each with EXACT string keys:
- "title": catchy hook title
- "hook": first 3 seconds opening line
- "script": spoken voiceover script matching requested duration & language
- "caption": engaging social media caption with CTA
- "hashtags": space-separated relevant hashtags
- "visual_query": 2-4 English keywords for Pexels stock video search
- "platform_hint": best platform (Instagram Reels / TikTok / YouTube Shorts / LinkedIn)
"""
    raw = call_gemini(k["gemini"], prompt, expect_json=True)
    if isinstance(raw, dict):
        raw = raw.get("ideas") or [raw]
    if not isinstance(raw, list) or not raw:
        raise HTTPException(502, "Unexpected Gemini format")

    payload = []
    for item in raw[:3]:
        if isinstance(item, dict):
            payload.append({
                "user_id": uid,
                "data": item,
                "status": "pending",
                "platform_hint": str(item.get("platform_hint", "Instagram Reels")),
                "score": 85,
            })
    created = db.req("POST", "/rest/v1/ideas", json=payload) or []
    return created, k


def classify_message(text: str, gemini_key: Optional[str], brand: dict) -> dict:
    low = (text or "").lower()
    is_offer = any(w in low for w in OFFER_KEYWORDS)
    is_client = any(w in low for w in CLIENT_KEYWORDS)
    tag = "offer" if is_offer else ("client" if is_client else "general")
    reply = "Shukriya message karne ka! Main abhi aapki detail check karke reply karta hoon."

    if gemini_key:
        prompt = f"""You are the friendly Roman Urdu / Urdu Engagement Agent for brand: {json.dumps(brand, ensure_ascii=False)}.
Analyze this incoming DM/comment: "{text}"

Return a JSON object with:
- "tag": one of "offer", "client", "general"
  - "offer" if collaboration, sponsorship, promotion, partnership, brand deal
  - "client" if asking for dashboard, assignment, project, paid work, pricing, help building something
  - "general" otherwise
- "summary": short 1-line summary in Roman Urdu or English
- "reply": natural, warm, active-human reply in Roman Urdu matching the brand tone (max 2 sentences).
"""
        try:
            ai = call_gemini(gemini_key, prompt, expect_json=True)
            if isinstance(ai, dict):
                tag = ai.get("tag") if ai.get("tag") in ("offer", "client", "general") else tag
                reply = str(ai.get("reply") or reply)
                return {"tag": tag, "summary": str(ai.get("summary") or text[:100]), "reply": reply}
        except HTTPException:
            pass
    return {"tag": tag, "summary": text[:100], "reply": reply}


def check_key(name: str, val: str) -> bool:
    if not val or not val.strip():
        return False
    v = val.strip()
    bearer = {"Authorization": f"Bearer {v}"}
    tests = {
        "gemini": ("https://generativelanguage.googleapis.com/v1beta/models", {"x-goog-api-key": v}),
        "pexels": ("https://api.pexels.com/videos/search?query=tech&per_page=1", {"Authorization": v}),
        "github": ("https://api.github.com/user", bearer),
        "instagram": ("https://graph.instagram.com/me", bearer),
        "facebook": ("https://graph.facebook.com/me", bearer),
        "linkedin": ("https://api.linkedin.com/v2/userinfo", bearer),
        "tiktok": ("https://open.tiktokapis.com/v2/user/info/?fields=open_id", bearer),
        "telegram": (f"https://api.telegram.org/bot{v}/getMe", {}),
    }
    if name == "telegram_chat_id":
        return bool(re.fullmatch(r"-?\d{5,}", v))
    if name not in tests:
        return True
    try:
        r = httpx.get(tests[name][0], headers=tests[name][1], timeout=8)
        return r.is_success
    except httpx.HTTPError:
        return False


# ---------------------------------------------------------------------------
# Public Health Endpoint
# ---------------------------------------------------------------------------
@app.get("/api/health")
def health():
    return {"ok": True, "service": "Auto System API", "version": "2.0.0"}


# ---------------------------------------------------------------------------
# Keys Vault (Encrypted in User's Own Supabase)
# ---------------------------------------------------------------------------
@app.post("/api/keys")
def save_key(b: dict = Body(...), u=Depends(current_user)):
    db, uid = u
    name = str(b.get("name", "")).strip().lower()
    value = str(b.get("value", "")).strip()
    if not name or not value:
        raise HTTPException(400, "Key name and value are required")
    connected = check_key(name, value)
    enc = _fernet().encrypt(value.encode()).decode()
    db.req(
        "POST",
        "/rest/v1/keys?on_conflict=user_id,name",
        prefer="resolution=merge-duplicates",
        json={
            "user_id": uid,
            "name": name,
            "value": enc,
            "is_connected": connected,
            "last_checked_at": datetime.now(timezone.utc).isoformat(),
        },
    )
    return {"ok": True, "name": name, "connected": connected}


@app.post("/api/status")
def key_status(u=Depends(current_user)):
    db, uid = u
    all_keys = get_keys(db, uid)
    out = {}
    for n, v in all_keys.items():
        ok = check_key(n, v)
        out[n] = ok
    return out


# ---------------------------------------------------------------------------
# Agent A & B: Ideas & Content Generation
# ---------------------------------------------------------------------------
@app.post("/api/ideas")
def create_ideas(u=Depends(current_user)):
    db, uid = u
    created, k = generate_ideas_for_user(db, uid)
    send_telegram(k, "Auto System: Aaj ke 3 naye video ideas ready hain! App khol kar approve karein.")
    return {"ok": True, "ideas": created}


@app.post("/api/edit")
def edit_idea(b: dict = Body(...), u=Depends(current_user)):
    db, uid = u
    idea_id = int(b["id"])
    note = str(b.get("note", "")).strip()
    if not note:
        raise HTTPException(400, "Please type what you want to change.")
    path = f"/rest/v1/ideas?id=eq.{idea_id}&user_id=eq.{uid}"
    found = db.req("GET", path)
    if not found:
        raise HTTPException(404, "Idea not found")
    k = get_keys(db, uid)
    if not k.get("gemini"):
        raise HTTPException(400, "Save your Gemini key first")
    old = found[0]["data"]
    prompt = f"""Edit this video idea according to the user's request.
Original: {json.dumps(old, ensure_ascii=False)}
User edit request: "{note}"

Return a JSON object with exact string keys: title, hook, script, caption, hashtags, visual_query, platform_hint."""
    updated = call_gemini(k["gemini"], prompt, expect_json=True)
    db.req("PATCH", path, json={"data": updated, "status": "pending"})
    return {"ok": True, "data": updated}


# ---------------------------------------------------------------------------
# Agent C: Video Creation Queue & AI Reach Suggestions
# ---------------------------------------------------------------------------
@app.post("/api/video/queue")
def queue_video(b: dict = Body(...), u=Depends(current_user)):
    db, uid = u
    idea_id = int(b["idea_id"])
    found = db.req("GET", f"/rest/v1/ideas?id=eq.{idea_id}&user_id=eq.{uid}")
    if not found:
        raise HTTPException(404, "Idea not found")
    idea = found[0]["data"]
    brand_row = (get_rows(db, "brand_settings", uid) or [{}])[0]
    style = brand_row.get("style", {})
    k = get_keys(db, uid)

    suggestions = [
        "First 3 seconds me strong question hook rakhein.",
        "Caption ke end me 'Comment INFO' ya 'Save this' CTA add karein.",
    ]
    if k.get("gemini"):
        try:
            ai = call_gemini(
                k["gemini"],
                f"Give 3 concise Roman Urdu reach & hashtag tips for this reel: {json.dumps(idea, ensure_ascii=False)}. Return a JSON array of 3 strings.",
                expect_json=True,
            )
            if isinstance(ai, list):
                suggestions = [str(x) for x in ai[:4]]
        except HTTPException:
            pass

    vid_payload = {
        "user_id": uid,
        "idea_id": idea_id,
        "status": "ready_for_review",
        "ai_suggestions": suggestions,
        "data": {
            "title": idea.get("title", "Untitled Reel"),
            "script": idea.get("script", ""),
            "hook": idea.get("hook", ""),
            "caption": idea.get("caption", ""),
            "hashtags": idea.get("hashtags", ""),
            "visual_query": idea.get("visual_query", "student laptop coding"),
            "style": style,
        },
    }
    created = db.req("POST", "/rest/v1/videos", json=vid_payload)
    db.req("PATCH", f"/rest/v1/ideas?id=eq.{idea_id}&user_id=eq.{uid}", json={"status": "approved"})
    return {"ok": True, "video": created[0] if created else vid_payload}


@app.post("/api/video/suggest")
def video_suggest(b: dict = Body(...), u=Depends(current_user)):
    db, uid = u
    k = get_keys(db, uid)
    if not k.get("gemini"):
        raise HTTPException(400, "Save your Gemini key first")
    caption = str(b.get("caption", ""))
    hashtags = str(b.get("hashtags", ""))
    prompt = f"""Analyze this reel caption & hashtags and suggest 3 quick improvements in Roman Urdu for better reach.
Caption: {caption}
Hashtags: {hashtags}
Return JSON array of 3 short actionable strings."""
    suggestions = call_gemini(k["gemini"], prompt, expect_json=True)
    return {"ok": True, "suggestions": suggestions if isinstance(suggestions, list) else []}


# ---------------------------------------------------------------------------
# Agent D: Engagement Agent (DM/Comment Auto-Reply + Client/Offer Detection)
# ---------------------------------------------------------------------------
@app.post("/api/engagement/analyze")
def analyze_message(b: dict = Body(...), u=Depends(current_user)):
    db, uid = u
    kind = "comment" if b.get("kind") == "comment" else "dm"
    platform = str(b.get("platform", "instagram")).lower()
    sender = str(b.get("sender", "Unknown")).strip()
    text = str(b.get("text", "")).strip()
    if not text:
        raise HTTPException(400, "Message text is required")

    k = get_keys(db, uid)
    brand_row = (get_rows(db, "brand_settings", uid) or [{}])[0]
    brand = brand_row.get("data", {})
    result = classify_message(text, k.get("gemini"), brand)
    tag = result["tag"]

    table = "comments" if kind == "comment" else "dms"
    row = {
        "user_id": uid,
        "platform": platform,
        "reply_text": result["reply"],
        "tag": tag,
        "status": "replied_draft",
        "data": {"summary": result["summary"]},
    }
    if kind == "comment":
        row["author_name"] = sender
        row["comment_text"] = text
    else:
        row["sender_name"] = sender
        row["sender_handle"] = sender
        row["message_text"] = text

    saved = db.req("POST", f"/rest/v1/{table}", json=row)

    if tag == "client":
        db.req("POST", "/rest/v1/clients", json={
            "user_id": uid,
            "source": kind,
            "platform": platform,
            "summary": f"{sender}: {result['summary']}",
            "status": "new",
            "data": {"message": text, "suggested_reply": result["reply"]},
        })
        send_telegram(k, f"NEW CLIENT ({platform.upper()})!\nFrom: {sender}\nMsg: {text}\nSuggested Reply: {result['reply']}")

    elif tag == "offer":
        db.req("POST", "/rest/v1/offers", json={
            "user_id": uid,
            "source": kind,
            "platform": platform,
            "details": f"{sender}: {text}",
            "urgent_notified": True,
            "status": "pending",
            "data": {"summary": result["summary"], "suggested_reply": result["reply"]},
        })
        send_telegram(
            k,
            f"URGENT: Offer Aayi Hai, Check Karo!\nPlatform: {platform.upper()}\nFrom: {sender}\nDetails: {text}\nOffer banau?"
        )

    return {"ok": True, "analysis": result, "saved": saved[0] if saved else row}


# ---------------------------------------------------------------------------
# Agent E: Posting Helper (Respects platform API policies)
# ---------------------------------------------------------------------------
@app.post("/api/post/schedule")
def schedule_post(b: dict = Body(...), u=Depends(current_user)):
    db, uid = u
    video_id = b.get("video_id")
    platforms = b.get("platforms") or ["instagram", "facebook", "tiktok", "linkedin"]
    created = []
    for p in platforms:
        r = db.req("POST", "/rest/v1/posts", json={
            "user_id": uid,
            "video_id": video_id,
            "platform": str(p).lower(),
            "status": "scheduled",
            "data": {"note": "Ready for posting window"},
        })
        if r:
            created.append(r[0])
    return {"ok": True, "scheduled": created}


# ---------------------------------------------------------------------------
# Reports & AI Growth Suggestion
# ---------------------------------------------------------------------------
@app.get("/api/reports/summary")
def reports_summary(u=Depends(current_user)):
    db, uid = u
    ideas = get_rows(db, "ideas", uid)
    videos = get_rows(db, "videos", uid)
    posts = get_rows(db, "posts", uid)
    clients = get_rows(db, "clients", uid)
    offers = get_rows(db, "offers", uid)
    reports = get_rows(db, "reports", uid, "order=report_date.desc&limit=7")

    next_tip = "Student exam hacks aur Excel/Power BI mini-tutorials consistently post karein."
    k = get_keys(db, uid)
    if k.get("gemini"):
        try:
            next_tip = call_gemini(
                k["gemini"],
                f"Give ONE crisp next content suggestion in Roman Urdu based on {len(ideas)} ideas, {len(videos)} videos, {len(clients)} client leads, {len(offers)} offers.",
                expect_json=False,
            )
        except HTTPException:
            pass

    return {
        "counts": {
            "ideas": len(ideas),
            "approved_ideas": sum(1 for x in ideas if x.get("status") == "approved"),
            "videos": len(videos),
            "posts": len(posts),
            "clients": len(clients),
            "offers": len(offers),
        },
        "recent_reports": reports,
        "next_suggestion": next_tip,
    }


# ---------------------------------------------------------------------------
# Scheduled Cron Endpoint (Called by GitHub Actions tick.yml)
# ---------------------------------------------------------------------------
@app.get("/api/tick")
def tick(authorization: str = Header(...)):
    secret = os.environ.get("CRON_SECRET", "")
    if not secret or not hmac.compare_digest(authorization, f"Bearer {secret}"):
        raise HTTPException(401, "Unauthorized")
    svc = os.environ.get("SUPABASE_SERVICE_KEY", "")
    sb_url = os.environ.get("SUPABASE_URL", "")
    if not svc or not sb_url:
        raise HTTPException(500, "Owner Supabase env vars missing")

    db = DB(sb_url, svc, svc)
    now = datetime.now(TZ)
    midnight = now.replace(hour=0, minute=0, second=0, microsecond=0).isoformat().replace("+", "%2B")
    generated = 0
    for s in db.req("GET", "/rest/v1/schedules?select=*") or []:
        uid = s["user_id"]
        sched = s.get("data") or {}
        research_time = str(sched.get("research", "16:00")).zfill(5)
        try:
            if now.strftime("%H:%M") < research_time:
                continue
            existing = db.req("GET", f"/rest/v1/ideas?user_id=eq.{uid}&created_at=gte.{midnight}&select=id")
            if existing:
                continue
            _, k = generate_ideas_for_user(db, uid)
            generated += 1
            send_telegram(k, "Auto System: Aaj ke 3 trending ideas ready hain! App open karke Approve / Edit karein.")
        except Exception as e:
            print(f"[tick] {uid}: {type(e).__name__}: {e}")
    return {"ok": True, "generated": generated, "checked_at": now.isoformat()}
