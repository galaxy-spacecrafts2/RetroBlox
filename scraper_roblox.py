import os
import re
import requests
from bs4 import BeautifulSoup
from urllib.parse import urljoin, urlparse
import signal

URL = "https://web.archive.org/web/20101012015213/http://www.roblox.com/"
OUTPUT_HTML = "Default.aspx"
IMG_DIR = "images"
MAX_IMAGES = 40
IMG_TIMEOUT = 8

headers = {
    "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"
}

print("📥 Baixando página do Web Archive...")
resp = requests.get(URL, headers=headers, timeout=30)
if resp.status_code != 200:
    print(f"❌ Erro {resp.status_code}")
    exit(1)

soup = BeautifulSoup(resp.text, 'html.parser')

print("🧹 Limpando elementos do Web Archive...")
for el in soup.find_all(id=re.compile(r'wm-|wayback', re.I)):
    el.decompose()
for el in soup.find_all(class_=re.compile(r'wm-|wayback', re.I)):
    el.decompose()
for script in soup.find_all('script'):
    if script.get('src') and 'analytics.js' in script['src']:
        script.decompose()
    elif script.string and '__wm' in script.string:
        script.decompose()
for comment in soup.find_all(string=lambda t: t and ('BEGIN WAYBACK' in t or 'END WAYBACK' in t)):
    comment.extract()

regex_wb = r"^https?://web\.archive\.org/web/\d+[a-z_]?/"

os.makedirs(IMG_DIR, exist_ok=True)

print(f"🖼️ Baixando imagens (máx {MAX_IMAGES})...")
count = 0
for img in soup.find_all('img'):
    if count >= MAX_IMAGES:
        break
    src = img.get('src')
    if not src:
        continue
    full_url = urljoin(URL, src)
    basename = os.path.basename(urlparse(src).path)
    if not basename or '.' not in basename:
        basename = f"img_{abs(hash(src))}.png"
    local_path = os.path.join(IMG_DIR, basename)
    try:
        r = requests.get(full_url, headers=headers, timeout=IMG_TIMEOUT)
        if r.status_code == 200:
            with open(local_path, 'wb') as f:
                f.write(r.content)
            img['src'] = f"{IMG_DIR}/{basename}"
            count += 1
            print(f"  ✓ {basename}")
        else:
            img['src'] = re.sub(regex_wb, "", src)
    except Exception:
        img['src'] = re.sub(regex_wb, "", src)

print("🔗 Corrigindo links e srcs restantes...")
for tag in soup.find_all(href=True):
    tag['href'] = re.sub(regex_wb, "", tag['href'])
for tag in soup.find_all(src=True):
    if tag.name != 'img':
        tag['src'] = re.sub(regex_wb, "", tag['src'])

with open(OUTPUT_HTML, 'w', encoding='utf-8') as f:
    f.write(str(soup))

print(f"\n✅ HTML salvo: {OUTPUT_HTML} ({os.path.getsize(OUTPUT_HTML)//1024} KB)")
print(f"📁 Imagens baixadas: {count} arquivo(s) em /{IMG_DIR}")
