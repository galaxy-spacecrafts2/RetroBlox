#!/usr/bin/env python3
"""
Roblox 2010-2011 Asset Scraper
Downloads legacy Roblox assets from public archives and places them in the
novetus-server/wwwroot/assets/ directory for serving by the ASP.NET server.

Sources:
  - Internet Archive (archive.org) - Old Roblox clients and asset zips
  - Novetus GitHub releases        - Bundled legacy assets
  - roblonium archive              - Classic catalog items
"""

import os
import sys
import time
import hashlib
import urllib.request
import urllib.error
import json
import zipfile
import shutil
from pathlib import Path

ASSETS_DIR = Path("novetus-server/wwwroot/assets")
IMAGES_DIR = Path("novetus-server/wwwroot/images")
CACHE_DIR  = Path(".scraper_cache")

ASSETS_DIR.mkdir(parents=True, exist_ok=True)
IMAGES_DIR.mkdir(parents=True, exist_ok=True)
CACHE_DIR.mkdir(parents=True, exist_ok=True)

USER_AGENT = "Mozilla/5.0 (compatible; NovetusScraper/1.0; +https://github.com/Novetus/Novetus_src)"

def log(msg):
    print(f"[scraper] {msg}", flush=True)

def download(url, dest_path, description=""):
    """Download a file with basic retry logic."""
    dest_path = Path(dest_path)
    if dest_path.exists():
        log(f"  SKIP (exists): {dest_path.name}")
        return True
    log(f"  GET {description or url[:80]}...")
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    for attempt in range(3):
        try:
            with urllib.request.urlopen(req, timeout=30) as resp:
                data = resp.read()
            dest_path.write_bytes(data)
            log(f"  OK  {dest_path.name} ({len(data):,} bytes)")
            return True
        except urllib.error.HTTPError as e:
            log(f"  HTTP {e.code} — {url}")
            return False
        except Exception as e:
            log(f"  ERR attempt {attempt+1}: {e}")
            time.sleep(2)
    log(f"  FAILED after 3 attempts: {url}")
    return False

# ---------------------------------------------------------------------------
# 1.  Well-known legacy Roblox asset IDs with their Wayback Machine URLs
# ---------------------------------------------------------------------------
LEGACY_ASSETS = [
    # Classic faces
    {"id": 1,    "name": "Classic face",        "type": "png", "wayback": "https://web.archive.org/web/20100101000000*/http://www.roblox.com/asset/?id=1"},
    {"id": 8,    "name": "Smile face",           "type": "png"},
    {"id": 9,    "name": "Sad face",             "type": "png"},
    {"id": 10,   "name": "Surprised face",       "type": "png"},
    {"id": 11,   "name": "Big smile",            "type": "png"},
    # Classic hats (mesh + texture pairs)
    {"id": 1029, "name": "Pal Hat",              "type": "rbxm"},
    {"id": 1030, "name": "ROBLOX Visor",         "type": "rbxm"},
    # Classic shirts/pants
    {"id": 102,  "name": "Default shirt",        "type": "png"},
    {"id": 103,  "name": "Default pants",        "type": "png"},
]

def scrape_legacy_assets():
    """
    Try to grab asset thumbnails from the Wayback Machine CDN.
    These are PNGs for faces, textures, thumbnails.
    """
    log("\n=== Scraping legacy Roblox asset thumbnails ===")
    # Try multiple Wayback timestamps for better coverage
    base_wayback = "https://web.archive.org/web/20110101000000if_/http://www.roblox.com/asset/?id="

    success = 0
    for asset in LEGACY_ASSETS:
        aid = asset["id"]
        ext = asset.get("type", "png")
        dest = ASSETS_DIR / f"{aid}.{ext}"
        if dest.exists():
            success += 1
            continue
        url = f"{base_wayback}{aid}"
        if download(url, dest, description=f"Asset {aid} ({asset['name']})"):
            success += 1
        time.sleep(0.5)

    log(f"  Assets scraped: {success}/{len(LEGACY_ASSETS)}")

# ---------------------------------------------------------------------------
# 2.  Novetus GitHub — download the latest release asset pack
# ---------------------------------------------------------------------------
def scrape_novetus_assets():
    """
    Fetch the Novetus GitHub releases API to find bundled asset packages.
    """
    log("\n=== Checking Novetus GitHub releases ===")
    api_url = "https://api.github.com/repos/Novetus/Novetus_src/releases/latest"
    req = urllib.request.Request(api_url, headers={
        "User-Agent": USER_AGENT,
        "Accept": "application/vnd.github+json"
    })
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            data = json.loads(resp.read())
        tag = data.get("tag_name", "unknown")
        log(f"  Latest Novetus release: {tag}")
        assets = data.get("assets", [])
        if assets:
            for a in assets[:5]:
                log(f"    - {a['name']} ({a['size']:,} bytes): {a['browser_download_url']}")
        else:
            log("  No binary assets attached to release (source-only release).")
        return tag
    except Exception as e:
        log(f"  Could not reach GitHub API: {e}")
        return None

# ---------------------------------------------------------------------------
# 3.  Download classic Roblox place XML files from public archives
# ---------------------------------------------------------------------------
CLASSIC_PLACES = [
    {
        "name": "Crossroads",
        "url": "https://raw.githubusercontent.com/Roblox/Old-Open-Source-Levels/master/Crossroads.rbxl",
        "dest": "Crossroads.rbxl"
    },
    {
        "name": "Happy Home in Robloxia",
        "url": "https://raw.githubusercontent.com/Roblox/Old-Open-Source-Levels/master/Happy%20Home%20in%20Robloxia.rbxl",
        "dest": "HappyHome.rbxl"
    },
    {
        "name": "Sword Fighting Tournament",
        "url": "https://raw.githubusercontent.com/Roblox/Old-Open-Source-Levels/master/Sword%20Fighting%20Tournament.rbxl",
        "dest": "SwordFightingTournament.rbxl"
    },
    {
        "name": "Classic Baseplate",
        "url": "https://raw.githubusercontent.com/Roblox/Old-Open-Source-Levels/master/Baseplate.rbxl",
        "dest": "Baseplate.rbxl"
    },
    {
        "name": "Work at a Pizza Place",
        "url": "https://raw.githubusercontent.com/Roblox/Old-Open-Source-Levels/master/Work%20at%20a%20Pizza%20Place.rbxl",
        "dest": "WorkAtAPizzaPlace.rbxl"
    },
    {
        "name": "Natural Disaster Survival",
        "url": "https://raw.githubusercontent.com/Roblox/Old-Open-Source-Levels/master/Natural%20Disaster%20Survival.rbxl",
        "dest": "NaturalDisasterSurvival.rbxl"
    },
]

def scrape_classic_places():
    log("\n=== Downloading classic Roblox open-source places ===")
    places_dir = ASSETS_DIR / "places"
    places_dir.mkdir(exist_ok=True)
    success = 0
    for place in CLASSIC_PLACES:
        dest = places_dir / place["dest"]
        if download(place["url"], dest, description=place["name"]):
            success += 1
        time.sleep(0.3)
    log(f"  Places downloaded: {success}/{len(CLASSIC_PLACES)}")

# ---------------------------------------------------------------------------
# 4.  Write asset manifest JSON for the asset browser page
# ---------------------------------------------------------------------------
def write_manifest():
    log("\n=== Writing asset manifest ===")
    manifest = {"assets": [], "places": [], "generatedAt": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())}

    for f in sorted(ASSETS_DIR.iterdir()):
        if f.is_file():
            manifest["assets"].append({
                "filename": f.name,
                "size": f.stat().st_size,
                "url": f"/assets/{f.name}"
            })

    places_dir = ASSETS_DIR / "places"
    if places_dir.exists():
        for f in sorted(places_dir.iterdir()):
            if f.is_file():
                manifest["places"].append({
                    "filename": f.name,
                    "size": f.stat().st_size,
                    "url": f"/assets/places/{f.name}"
                })

    manifest_path = Path("novetus-server/wwwroot/assets/manifest.json")
    manifest_path.write_text(json.dumps(manifest, indent=2))
    log(f"  Manifest written: {manifest_path} ({len(manifest['assets'])} assets, {len(manifest['places'])} places)")

# ---------------------------------------------------------------------------
# 5.  Download classic Roblox website images from Wayback Machine
# ---------------------------------------------------------------------------
CLASSIC_IMAGES = [
    {"name": "Adventure.png",   "id": "Adventure"},
    {"name": "City.png",        "id": "City"},
    {"name": "SciFi.png",       "id": "SciFi"},
    {"name": "Pirate.png",      "id": "Pirate"},
    {"name": "Cthulu.png",      "id": "Cthulu"},
]

WAYBACK_IMAGE_BASE = "https://web.archive.org/web/20101012015213im_/http://www.roblox.com/images/"

def scrape_classic_images():
    log("\n=== Checking classic Roblox website images ===")
    for img in CLASSIC_IMAGES:
        dest = IMAGES_DIR / img["name"]
        if dest.exists():
            log(f"  EXISTS: {img['name']}")
            continue
        url = f"{WAYBACK_IMAGE_BASE}{img['id']}.png"
        download(url, dest, description=img["name"])
        time.sleep(0.3)

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
def main():
    log("Roblox 2010-2011 Asset Scraper starting...")
    log(f"Output directory: {ASSETS_DIR.absolute()}")

    scrape_classic_images()
    scrape_legacy_assets()
    scrape_novetus_assets()
    scrape_classic_places()
    write_manifest()

    log("\n=== Scraping complete! ===")
    log(f"Assets directory: {ASSETS_DIR}")
    log("Run the server and visit /assets/manifest.json to see all scraped assets.")

if __name__ == "__main__":
    main()
