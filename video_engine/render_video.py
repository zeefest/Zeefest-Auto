"""
Auto System v2.0 - FREE Faceless Video Renderer (Edge TTS + Pexels + FFmpeg)
Zero paid APIs required! Run locally OR inside GitHub Actions (.github/workflows/render_video.yml).
"""
import asyncio
import os
import subprocess
import sys
import requests
import edge_tts

VOICES = {
    "urdu": "ur-PK-AsadNeural",
    "roman_urdu": "ur-PK-UzmaNeural",
    "english": "en-US-AndrewMultilingualNeural",
}


async def generate_voice(script: str, lang_key: str, out_mp3: str) -> None:
    voice = VOICES.get(lang_key.lower().replace(" ", "_"), VOICES["english"])
    communicate = edge_tts.Communicate(script, voice=voice, rate="+5%")
    await communicate.save(out_mp3)


def download_pexels_clip(query: str, pexels_key: str, out_mp4: str) -> bool:
    if not pexels_key:
        return False
    r = requests.get(
        "https://api.pexels.com/videos/search",
        headers={"Authorization": pexels_key},
        params={"query": query, "orientation": "portrait", "per_page": 3},
        timeout=20,
    )
    if not r.ok:
        return False
    videos = r.json().get("videos", [])
    for v in videos:
        files = sorted(v.get("video_files", []), key=lambda x: x.get("height", 0), reverse=True)
        for f in files:
            if f.get("file_type") == "video/mp4" and f.get("link"):
                vid_data = requests.get(f["link"], timeout=45)
                if vid_data.ok:
                    with open(out_mp4, "wb") as fh:
                        fh.write(vid_data.content)
                    return True
    return False


def render_final_reel(bg_mp4: str, voice_mp3: str, title: str, out_mp4: str) -> None:
    safe_title = title.replace(":", " ").replace("'", "").replace('"', "")[:48]
    if os.path.exists(bg_mp4):
        cmd = [
            "ffmpeg", "-y",
            "-stream_loop", "-1", "-i", bg_mp4,
            "-i", voice_mp3,
            "-vf", (
                "scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,"
                f"drawtext=text='{safe_title}':fontcolor=white:fontsize=54:"
                "box=1:boxcolor=0x1d1259@0.75:boxborderw=22:x=(w-text_w)/2:y=220"
            ),
            "-c:v", "libx264", "-preset", "veryfast", "-c:a", "aac",
            "-shortest", "-pix_fmt", "yuv420p", out_mp4,
        ]
    else:
        # Clean gradient fallback canvas if no Pexels key provided
        cmd = [
            "ffmpeg", "-y",
            "-f", "lavfi", "-i", "color=c=#24155E:s=1080x1920:r=30",
            "-i", voice_mp3,
            "-vf", (
                f"drawtext=text='{safe_title}':fontcolor=white:fontsize=58:"
                "x=(w-text_w)/2:y=(h-text_h)/2"
            ),
            "-c:v", "libx264", "-preset", "veryfast", "-c:a", "aac",
            "-shortest", "-pix_fmt", "yuv420p", out_mp4,
        ]
    subprocess.run(cmd, check=True)


def main() -> None:
    script = os.environ.get("VIDEO_SCRIPT", "Assalam-o-Alaikum! Welcome to Zeefest Analytics. Ye free AI automation system hai.")
    title = os.environ.get("VIDEO_TITLE", "Auto System Reel")
    lang = os.environ.get("VIDEO_LANG", "english")
    query = os.environ.get("PEXELS_QUERY", "student coding laptop")
    pexels_key = os.environ.get("PEXELS_API_KEY", "").strip()
    out_mp4 = os.environ.get("OUT_FILE", "output_reel.mp4")

    voice_mp3 = "voice.mp3"
    bg_mp4 = "bg_clip.mp4"

    print(f"[1/3] Generating free Edge TTS voice ({lang})...")
    asyncio.run(generate_voice(script, lang, voice_mp3))

    print(f"[2/3] Fetching Pexels vertical stock video for '{query}'...")
    has_bg = download_pexels_clip(query, pexels_key, bg_mp4)
    print(f"      Background clip ready: {has_bg}")

    print(f"[3/3] Rendering 1080x1920 vertical reel -> {out_mp4}")
    render_final_reel(bg_mp4 if has_bg else "", voice_mp3, title, out_mp4)
    print("DONE! Reel saved at:", out_mp4)


if __name__ == "__main__":
    try:
        main()
    except Exception as exc:
        print(f"Render error: {exc}", file=sys.stderr)
        sys.exit(1)
