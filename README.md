# Auto System v2.0 — FREE AI Content Automation System

Complete multi-user product for **Zeefest Analytics** (and anyone who downloads the APK). **0 Rs budget** — uses only free APIs (Gemini Free, Supabase Free, Vercel Hobby, Pexels Free, Edge TTS, GitHub Actions).

---

## What's New in v2.0 (Upgraded from v0.1)
- **All 10 Flutter 3D Screens** (clean modular `lib/core`, `lib/screens`, `lib/widgets` architecture with 5-tab Bottom Navigation Bar)
  1. Welcome / Login / Signup with 3D Hero icon & secure credential storage
  2. Brand Setup Wizard (Zeefest Analytics defaults + multi-select video topics)
  3. My Keys Vault (encrypted storage + live Green/Red status + Pexels key)
  4. In-App Step-by-Step Guide (8 services with Copy Link + Open Site buttons)
  5. Schedule Settings (native time pickers, `Asia/Karachi` PKT timezone)
  6. Video Style Settings (Faceless/Animated/Screen/Text + **30-sec Clone Voice uploader**)
  7. Home / Today's 3 Ideas (Approve & Queue to Video Review, "Aisa Aisa Karo" AI Edit, Reject)
  8. Video Review Screen (preview card, caption/hashtags, **AI Reach Suggestions**, Final Approve & Schedule)
  9. Inbox & Leads Screen (Filter Chips, **CLIENT red badge**, **urgent OFFER alert banner**, AI Roman Urdu Auto-Reply)
  10. Reports & Growth Screen (KPI 3D cards + AI next content suggestion)
- **Full FastAPI Backend (`backend/api/index.py`)**: CORS enabled, safe Supabase URL regex, robust Gemini JSON parser, all 5 agents, Client/Offer detection + instant Telegram alerts.
- **Free Faceless Video Engine (`video_engine/render_video.py`)**: Edge TTS neural voice (Urdu / Roman Urdu / English) + Pexels HD vertical clips + FFmpeg text overlay.
- **3 Free GitHub Actions Workflows**:
  - `build_apk.yml` — **Cloud APK Builder** (NO Android Studio needed on your PC!)
  - `render_video.yml` — **Cloud Faceless Reel Renderer**
  - `tick.yml` — **30-min Free Scheduler** calling `/api/tick`

---

## Step 1: Supabase Setup (FREE)
1. Go to [supabase.com](https://supabase.com/dashboard) and create a free project.
2. Open **SQL Editor**, paste the entire `database/schema.sql`, and click **Run**.
3. For quick testing: go to **Authentication → Providers → Email** and turn off **Confirm email**.
4. Copy your **Project URL** and **anon public key** from **Settings → API**.

---

## Step 2: Deploy Backend on Vercel (FREE)
1. Push this entire `AutoSystem_v2` folder to a **private GitHub repository**.
2. Go to [vercel.com/new](https://vercel.com/new), import your repo, and set **Root Directory** to `backend`.
3. Add these **Environment Variables** in Vercel:
   - `ENC_KEY` — Generate once using Python:
     ```bash
     python -c "import base64,os;print(base64.urlsafe_b64encode(os.urandom(32)).decode())"
     ```
   - `CRON_SECRET` — Any long random password.
   - `SUPABASE_URL` — Owner's Supabase URL (used by `/api/tick` scheduler).
   - `SUPABASE_SERVICE_KEY` — Owner's Supabase `service_role` key (**never** put this inside the app!).
4. Click **Deploy** and copy your Vercel URL (e.g. `https://auto-system-api.vercel.app`).

*(Optional)* For automated daily 4:00 PM PKT ideas: in GitHub repo **Settings → Secrets and variables → Actions**, add:
- `BACKEND_URL` (no trailing slash)
- `CRON_SECRET` (same as Vercel)
- `PEXELS_API_KEY` (optional, for `render_video.yml`)

---

## Step 3: Build Android APK (2 Easy Ways)

### Option A — EASIEST (No PC / Android Studio needed!)
1. Push this folder to your GitHub repo.
2. Open the **Actions** tab on GitHub → click **Build Android APK (Free Cloud)** → click **Run workflow**.
3. Wait ~4–6 minutes, then download **AutoSystem-v2-APK** (`app-release.apk`) and install it on your phone!

### Option B — Local PC (VS Code / Flutter)
```bash
cd app
flutter create . --platforms=android --project-name auto_system
# Add INTERNET permission inside android/app/src/main/AndroidManifest.xml:
# <uses-permission android:name="android.permission.INTERNET"/>
# Set android:label="Auto System"
flutter pub get
dart run flutter_launcher_icons
flutter build apk --release
```
APK output path: `app/build/app/outputs/flutter-apk/app-release.apk`

---

## Step 4: First Login in the App
1. Open **Auto System** on your phone.
2. Paste your **Backend URL (Vercel)**, **Supabase URL**, and **Supabase Anon Key**.
3. Sign up with your email/password.
4. Go to **Setup → Brand Setup Wizard**, **Video Style**, **Schedule**, then **My Keys Vault**.
5. Add your **Gemini Free API Key** (from [aistudio.google.com/apikey](https://aistudio.google.com/apikey)). Check it turns **Green**.
6. Go to **Ideas** tab and tap **Get 3 New Trending Ideas**!

---

## Honest Platform Limits
- **Instagram / Facebook / TikTok Posting**: Meta & TikTok require app review for public posting by other users. Unreviewed TikTok apps post privately/as drafts.
- **DMs API**: General API access to TikTok and LinkedIn DMs is restricted. In v2.0, the **Inbox & Leads** screen lets you paste or feed DMs/comments from any platform for instant AI Roman Urdu reply drafting + Client/Offer detection + Telegram alerts.
- **Vercel Hobby Tier**: Free plan is for non-commercial use; check Vercel's terms before paid client hosting.
