#!/usr/bin/env python3
"""
Roblox 2010 Fast Downloader — parallel, timeout-safe
Downloads only what's needed; gracefully skips 503/404.
"""
import os, re, time, urllib.request, urllib.error, shutil
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor, as_completed

WAYBACK   = "https://web.archive.org"
RBX       = "http://www.roblox.com"
TS_IMG    = "20110901233646"
TS_MAIN   = "20101012015213"
WWWROOT   = Path("novetus-server/wwwroot")
CSS_DIR   = WWWROOT / "css"
IMG_DIR   = WWWROOT / "images"
JS_DIR    = WWWROOT / "js"

for d in [CSS_DIR, IMG_DIR, JS_DIR]:
    d.mkdir(parents=True, exist_ok=True)

UA = "Mozilla/5.0 (compatible; archive-dl/1.0)"

def fetch(url, dest, timeout=12):
    dest = Path(dest)
    if dest.exists() and dest.stat().st_size > 50:
        return (True, str(dest.name), "cached")
    dest.parent.mkdir(parents=True, exist_ok=True)
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            data = r.read()
        if len(data) < 10:
            return (False, str(dest.name), f"empty {url}")
        dest.write_bytes(data)
        return (True, str(dest.name), f"{len(data):,}b")
    except Exception as e:
        return (False, str(dest.name), str(e)[:60])

# ── 1. CSS is already downloaded at /tmp/allcss_test.css ─────────────────────
print("\n=== 1. Loading AllCSS ===")
src = Path("/tmp/allcss_test.css")
if not src.exists() or src.stat().st_size < 1000:
    ok, _, msg = fetch(
        f"{WAYBACK}/web/{TS_MAIN}cs_/{RBX}/CSS/Base/CSS/AllCSS.ashx?v=20100924qrwef&t=RBX2",
        src)
    print(f"  Download: {msg}")
css_text = src.read_text(errors="replace")
print(f"  Loaded {len(css_text):,} chars")

# ── 2. Extract all image URLs from CSS ───────────────────────────────────────
print("\n=== 2. Extracting image URLs ===")
URL_RE = re.compile(r"url\(['\"]?(/web/[^'\"\)\s]+)['\"]?\)")
wayback_urls = list(dict.fromkeys(URL_RE.findall(css_text)))   # unique, ordered
print(f"  Found {len(wayback_urls)} unique URLs")

# ── 3. Build url→local-path map ───────────────────────────────────────────────
url_map = {}   # wayback partial → local web path

def map_url(wb_partial):
    """Given /web/TSIM_/http://www.roblox.com/path return (full_url, local_path, web_path)."""
    full_url = WAYBACK + wb_partial
    m = re.search(r"/web/\d+[a-z_]+/http[s]?://[^/]+(/.+)", wb_partial)
    if not m:
        return None, None, None
    orig = m.group(1).split("?")[0]
    # build local path mirroring roblox URL structure
    local = WWWROOT / orig.lstrip("/")
    web   = "/" + orig.lstrip("/")
    return full_url, local, web

tasks = []
for wb in wayback_urls:
    full_url, local_path, web_path = map_url(wb)
    if full_url:
        url_map[wb] = web_path
        tasks.append((full_url, local_path))

# ── 4. Parallel download (max 8 workers) ─────────────────────────────────────
print(f"\n=== 3. Parallel download of {len(tasks)} assets ===")
results_ok = 0
results_fail = 0

def do_fetch(args):
    url, dest = args
    return fetch(url, dest, timeout=10)

with ThreadPoolExecutor(max_workers=8) as pool:
    futs = {pool.submit(do_fetch, t): t for t in tasks}
    for i, fut in enumerate(as_completed(futs), 1):
        ok, name, msg = fut.result()
        if ok:
            results_ok += 1
            if results_ok <= 10 or results_ok % 20 == 0:
                print(f"  [{i}/{len(tasks)}] OK {name} ({msg})")
        else:
            results_fail += 1

print(f"  Downloaded: {results_ok} ok, {results_fail} failed/skipped")

# ── 5. Rewrite CSS ────────────────────────────────────────────────────────────
print("\n=== 4. Rewriting CSS ===")

def replace_url(m):
    wb = m.group(1)
    if wb in url_map:
        return f"url('{url_map[wb]}')"
    # fallback: extract the roblox path directly
    path_m = re.search(r"/web/\d+[a-z_]+/http[s]?://[^/]+(/.+)", wb)
    if path_m:
        clean = path_m.group(1).split("?")[0]
        return f"url('{clean}')"
    return m.group(0)

converted = URL_RE.sub(replace_url, css_text)
# Strip Wayback JS comment block appended at end
converted = re.sub(r"/\*\s*FILE ARCHIVED ON.*$", "", converted, flags=re.DOTALL).strip()

out_css = CSS_DIR / "roblox2010.css"
out_css.write_text(converted, encoding="utf-8")
print(f"  Written: {out_css} ({out_css.stat().st_size:,}b)")

# ── 6. Download the real 2010 homepage HTML ───────────────────────────────────
print("\n=== 5. Downloading Default.aspx HTML ===")
raw_html_path = Path("/tmp/roblox2010_raw.html")
ok, _, msg = fetch(
    f"{WAYBACK}/web/{TS_MAIN}/{RBX}/Default.aspx",
    raw_html_path, timeout=20)
print(f"  {msg}")

html = raw_html_path.read_text(errors="replace")
print(f"  Raw HTML: {len(html):,} chars")

# ── 7. Patch the HTML ─────────────────────────────────────────────────────────
print("\n=== 6. Patching HTML ===")

# Remove Wayback Machine injected toolbar/scripts
html = re.sub(r'<!-- BEGIN WAYBACK.*?<!-- END WAYBACK[^\n]*\n?', '', html, flags=re.DOTALL)
html = re.sub(r'<script[^>]+web-static\.archive\.org[^>]*>.*?</script>', '', html, flags=re.DOTALL|re.IGNORECASE)
html = re.sub(r'<link[^>]+web-static\.archive\.org[^>]*/?>',  '', html, flags=re.IGNORECASE)
html = re.sub(r'<div id="wm-ipp.*?</div>\s*</div>',           '', html, flags=re.DOTALL|re.IGNORECASE)

# Replace AllCSS with our local converted version
html = re.sub(
    r'<link[^>]+AllCSS\.ashx[^>]*/?>',
    '<link href="/css/roblox2010.css" rel="stylesheet" type="text/css"/>',
    html, flags=re.IGNORECASE)

# All remaining wayback CSS links → our CSS
html = re.sub(r'href="/web/\d+cs_/[^"]*"', 'href="/css/roblox2010.css"', html)

# Download + rewrite JS src attrs
def rewrite_js(m):
    full = m.group(0)
    pm = re.search(r'/web/\d+js_/http[s]?://[^/]+(/.+?\.js)', full)
    if pm:
        fname = Path(pm.group(1)).name
        dest  = JS_DIR / fname
        url   = WAYBACK + re.search(r'"/web/[^"]*"', full).group(0).strip('"')
        fetch(url, dest, timeout=8)
        return f'src="/js/{fname}"'
    return full
html = re.sub(r'src="/web/\d+js_/[^"]*\.js[^"]*"', rewrite_js, html)

# Rewrite all remaining wayback image/asset src attrs  
def rewrite_src(m):
    attr  = m.group(1)
    wb    = m.group(2)
    pm    = re.search(r'/web/\d+[a-z_]+/http[s]?://[^/]+(/.+)', wb)
    if pm:
        orig  = pm.group(1).split("?")[0].split('"')[0].split("'")[0]
        local = WWWROOT / orig.lstrip("/")
        lurl  = WAYBACK + wb
        fetch(lurl, local, timeout=8)
        return f'{attr}="/{orig.lstrip("/")}"'
    return m.group(0)
html = re.sub(r'(src)="/web/(\d+[a-z_]+/http[s]?://[^"]*)"', rewrite_src, html)

# Any remaining /web/... hrefs that weren't handled — set to #
html = re.sub(r'(href|src)="/web/\d+[a-z_]*/http[s]?://[^"]*"',
              lambda m: f'{m.group(1)}="#"', html)

# Fix form action to use our API
html = re.sub(r'action="[^"]*Default\.aspx[^"]*"',
              'action="#" onsubmit="return rbxLogin(event)"', html)

# Inject our auth bridge + jQuery before </body>
bridge = r"""
<script src="/js/jquery.min.js"></script>
<script>
(function(){
  function getToken(){ return localStorage.getItem('rbx_token'); }
  function getUser(){  return localStorage.getItem('rbx_username'); }

  function showLoggedIn(u){
    var el=document.getElementById('AuthenticationBannerSpan');
    if(el) el.innerHTML='<span style="color:#fff;font-size:11px;font-weight:bold;">'+u+'</span>'
      +' | <a href="#" style="color:#fff;" onclick="rbxLogout();return false;">Logout</a>';
  }

  window.rbxLogin=function(e){
    e&&e.preventDefault();
    var u=document.getElementById('ctl00_cphRoblox_rbxLoginView_lvLoginView_UsernameTextBox')
       ||document.getElementById('txtUsername');
    var p=document.getElementById('ctl00_cphRoblox_rbxLoginView_lvLoginView_PasswordTextBox')
       ||document.getElementById('txtPassword');
    if(!u||!p){alert('Login form not found.');return false;}
    fetch('/api/auth/login',{method:'POST',
      headers:{'Content-Type':'application/json'},
      body:JSON.stringify({username:u.value.trim(),password:p.value})
    }).then(r=>r.json()).then(d=>{
      if(d.token){
        localStorage.setItem('rbx_token',d.token);
        localStorage.setItem('rbx_username',d.username);
        localStorage.setItem('rbx_userId',d.userId);
        showLoggedIn(d.username);
      }else{ alert(d.error||'Login failed.'); }
    }).catch(()=>alert('Server error.'));
    return false;
  };

  window.rbxLogout=function(){
    ['rbx_token','rbx_username','rbx_userId'].forEach(k=>localStorage.removeItem(k));
    location.reload();
  };

  document.addEventListener('DOMContentLoaded',function(){
    var u=getUser();
    if(u) showLoggedIn(u);

    var navMap={
      'My ROBLOX':'/',  'Games':'/games.html', 'Forum':'/forum.html',
      'Studio':'/studio.html', 'Builders Club':'/register.html',
      'Catalog':'/catalog.html', 'People':'/people.html'
    };
    document.querySelectorAll('#ctl00_Menu_MenuUL a').forEach(function(a){
      var t=a.textContent.trim();
      if(navMap[t]) a.href=navMap[t];
    });
    var reg=document.querySelector('a[href*="NewUser"]');
    if(reg) reg.href='/register.html';
  });
})();
</script>"""

html = html.replace("</body>", bridge + "\n</body>")

# ── 8. Write patched Default.aspx ────────────────────────────────────────────
out = WWWROOT / "Default.aspx"
out.write_text(html, encoding="utf-8")
print(f"  Written: {out} ({out.stat().st_size:,}b)")

# ── 9. Also download the Forum HTML ──────────────────────────────────────────
print("\n=== 7. Forum.aspx ===")
raw_forum = Path("/tmp/roblox2010_forum_raw.html")
ok, _, msg = fetch(f"{WAYBACK}/web/{TS_MAIN}/{RBX}/Forum/Default.aspx", raw_forum, timeout=20)
print(f"  {msg}")
if ok:
    fh = raw_forum.read_text(errors="replace")
    fh = re.sub(r'<!-- BEGIN WAYBACK.*?<!-- END WAYBACK[^\n]*\n?', '', fh, flags=re.DOTALL)
    fh = re.sub(r'<script[^>]+web-static\.archive\.org[^>]*>.*?</script>', '', fh, flags=re.DOTALL|re.IGNORECASE)
    fh = re.sub(r'<link[^>]+web-static\.archive\.org[^>]*/?>',  '', fh, flags=re.IGNORECASE)
    fh = re.sub(r'<link[^>]+AllCSS\.ashx[^>]*/?>',
        '<link href="/css/roblox2010.css" rel="stylesheet" type="text/css"/>',
        fh, flags=re.IGNORECASE)
    fh = re.sub(r'(href|src)="/web/\d+[a-z_]*/http[s]?://[^"]*"',
        lambda m: f'{m.group(1)}="#"', fh)
    fh = fh.replace("</body>", bridge + "\n</body>")
    forum_out = WWWROOT / "forum_original.html"
    forum_out.write_text(fh, encoding="utf-8")
    print(f"  Written: {forum_out}")

# ── 10. Download jQuery ───────────────────────────────────────────────────────
print("\n=== 8. jQuery ===")
jq = JS_DIR / "jquery.min.js"
if not jq.exists():
    ok, _, msg = fetch("https://code.jquery.com/jquery-1.6.4.min.js", jq)
    print(f"  jquery: {msg}")
else:
    print("  jQuery cached")

print(f"\n=== DONE ===")
print(f"  CSS:   {CSS_DIR}/roblox2010.css")
print(f"  HTML:  {WWWROOT}/Default.aspx")
print(f"  Imgs:  {results_ok} downloaded, {results_fail} skipped")
