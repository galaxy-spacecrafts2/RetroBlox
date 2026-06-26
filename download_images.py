#!/usr/bin/env python3
"""
Roblox 2010 Image Downloader — usa curl (timeout confiável)
"""
import re, time, subprocess, sys
from pathlib import Path

WAYBACK  = "https://web.archive.org"
RBX      = "http://www.roblox.com"
WWWROOT  = Path("novetus-server/wwwroot")
CSS_PATH = WWWROOT / "css" / "roblox2010.css"
LOG_PATH = Path("/tmp/rbx_img.log")

TIMESTAMPS = [
    "20100924000000",
    "20101012015213",
    "20110901233646",
    "20130601000000",
]

UA = "Mozilla/5.0 (Windows NT 6.1; rv:60.0) Gecko/20100101 Firefox/60.0"

TRANSPARENT_PNG = bytes([
    0x89,0x50,0x4E,0x47,0x0D,0x0A,0x1A,0x0A,
    0x00,0x00,0x00,0x0D,0x49,0x48,0x44,0x52,
    0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x01,
    0x08,0x06,0x00,0x00,0x00,0x1F,0x15,0xC4,0x89,
    0x00,0x00,0x00,0x0A,0x49,0x44,0x41,0x54,
    0x78,0x9C,0x62,0x00,0x00,0x00,0x02,0x00,0x01,
    0xE2,0x21,0xBC,0x33,
    0x00,0x00,0x00,0x00,0x49,0x45,0x4E,0x44,0xAE,0x42,0x60,0x82,
])

WHITE_JPEG = bytes([
    0xFF,0xD8,0xFF,0xE0,0x00,0x10,0x4A,0x46,0x49,0x46,0x00,0x01,
    0x01,0x00,0x00,0x01,0x00,0x01,0x00,0x00,
    0xFF,0xDB,0x00,0x43,0x00,
    8,6,6,7,6,5,8,7,7,7,9,9,8,10,12,20,13,12,11,11,12,25,18,19,
    15,20,29,26,31,30,29,26,28,28,32,36,46,39,32,34,44,35,28,28,
    40,55,41,44,48,49,52,52,52,31,39,57,61,56,50,60,46,51,52,50,
    0xFF,0xC0,0x00,0x0B,0x08,0x00,0x01,0x00,0x01,0x01,0x01,0x11,0x00,
    0xFF,0xC4,0x00,0x1F,0x00,0x00,0x01,0x05,0x01,0x01,0x01,0x01,0x01,
    0x01,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x01,0x02,0x03,0x04,
    0x05,0x06,0x07,0x08,0x09,0x0A,0x0B,
    0xFF,0xDA,0x00,0x08,0x01,0x01,0x00,0x00,0x3F,0x00,
    0xFB,0xD2,0x8A,0x28,0x03,0xFF,0xD9,
])

def log(msg):
    print(msg, flush=True)
    with open(LOG_PATH, "a") as f:
        f.write(msg + "\n")

def curl_fetch(url, dest, max_time=12):
    """Use curl for reliable timeout. Returns (ok, info)."""
    dest = Path(dest)
    dest.parent.mkdir(parents=True, exist_ok=True)
    tmp = str(dest) + ".tmp"
    try:
        r = subprocess.run(
            ["curl", "-s", "-L", "-o", tmp,
             "--max-time", str(max_time),
             "--connect-timeout", "8",
             "--retry", "1", "--retry-delay", "2",
             "-A", UA,
             "-w", "%{http_code}",
             url],
            capture_output=True, text=True, timeout=max_time + 8
        )
        code = r.stdout.strip()
        p = Path(tmp)
        if p.exists():
            sz = p.stat().st_size
            if code == "200" and sz > 50:
                p.rename(dest)
                return True, f"{sz:,}b"
            p.unlink(missing_ok=True)
        return False, f"HTTP{code}"
    except subprocess.TimeoutExpired:
        Path(tmp).unlink(missing_ok=True)
        return False, "curl-timeout"
    except Exception as e:
        Path(tmp).unlink(missing_ok=True)
        return False, str(e)[:40]

def write_placeholder(dest):
    dest = Path(dest)
    dest.parent.mkdir(parents=True, exist_ok=True)
    if dest.suffix.lower() in (".jpg", ".jpeg"):
        dest.write_bytes(WHITE_JPEG)
    else:
        dest.write_bytes(TRANSPARENT_PNG)

def download_image(rblx_path, dest):
    dest = Path(dest)
    rblx_path = rblx_path.lstrip("/")

    if dest.exists() and dest.stat().st_size > 50:
        return True, "cached"

    # Try im_ (image CDN) then plain, across timestamps
    urls = []
    for ts in TIMESTAMPS:
        urls.append(f"{WAYBACK}/web/{ts}im_/{RBX}/{rblx_path}")
    for ts in TIMESTAMPS[-2:]:
        urls.append(f"{WAYBACK}/web/{ts}/{RBX}/{rblx_path}")

    for url in urls:
        ok, info = curl_fetch(url, dest)
        if ok:
            return True, info
        time.sleep(0.8)

    write_placeholder(dest)
    return False, "placeholder"

# ── Parse CSS ──────────────────────────────────────────────────────────────
css = CSS_PATH.read_text(errors="replace")
LOCAL_RE   = re.compile(r"url\(['\"]?(/[^'\"\)\s]+\.(png|jpg|jpeg|gif|ico))['\"]?\)", re.I)
WAYBACK_RE = re.compile(r"url\(['\"]?(/web/\d+[a-z_]*/[^'\"\)\s]+)['\"]?\)", re.I)

tasks = {}
for m in LOCAL_RE.finditer(css):
    lp   = m.group(1)
    dest = WWWROOT / lp.lstrip("/")
    if not dest.exists() or dest.stat().st_size < 20:
        tasks[lp] = dest

for m in WAYBACK_RE.finditer(css):
    pm = re.search(r"/web/\d+[a-z_]*/http[s]?://[^/]+(/.+)", m.group(1))
    if pm:
        orig = pm.group(1).split("?")[0]
        dest = WWWROOT / orig.lstrip("/")
        if not dest.exists() or dest.stat().st_size < 20:
            tasks[orig] = dest

total = len(tasks)
open(LOG_PATH, "w").close()
log(f"START {time.strftime('%H:%M:%S')} — {total} imagens")

ok_count = ph_count = 0
for i, (rblx_path, dest) in enumerate(tasks.items(), 1):
    ok, status = download_image(rblx_path, dest)
    if ok and status not in ("placeholder",):
        ok_count += 1
        tag = "OK"
    else:
        ph_count += 1
        tag = "PH"
    log(f"[{i:3}/{total}] {tag} {str(Path(dest).relative_to(WWWROOT))[:55]:55} {status}")
    time.sleep(0.3)

log(f"\nDONE {time.strftime('%H:%M:%S')}")
log(f"Downloaded: {ok_count} | Placeholders: {ph_count} | Total: {total}")
