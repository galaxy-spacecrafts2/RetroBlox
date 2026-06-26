<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8"/>
    <meta http-equiv="X-UA-Compatible" content="IE=edge"/>
    <title>Free Games at ROBLOX.com - Build and Play</title>
    <meta name="description" content="Free Games and Building Games! A virtual world with user-created games, battles, and awesome destruction. Build, battle, chat, or just hang out online."/>
    <link rel="stylesheet" href="/css/roblox2010.css"/>
</head>
<body>
<div id="MasterContainer">

<!-- HEADER -->
<div id="HeaderContainer">
    <div id="Header">
        <div id="Banner">
            <div id="Options">
                <div id="Authentication" id="auth-nav">
                    <span id="auth-links">
                        <a href="/login.html">Login</a>
                        <a href="/register.html">Register</a>
                    </span>
                    <span id="logged-in-links" style="display:none;">
                        <span style="color:#ccc;font-size:11px;">Welcome, <strong id="nav-username" style="color:#e87722;"></strong></span>
                        <a href="#" onclick="logout(); return false;" style="background:#555;">Logout</a>
                    </span>
                </div>
            </div>
            <a href="/" id="Logo-text">
                R<span>O</span>BL<span>O</span>X
            </a>
        </div>
    </div>
    <div class="Navigation">
        <ul>
            <li><a href="/" class="active">My ROBLOX</a></li>
            <li><a href="/games.html">Games</a></li>
            <li><a href="/catalog.html">Catalog</a></li>
            <li><a href="/people.html">People</a></li>
            <li><a href="/forum.html">Forum</a></li>
            <li><a href="/studio.html">Studio</a></li>
            <li><a href="/news.html">News</a></li>
            <li><a href="/help.html">Help</a></li>
        </ul>
    </div>
</div>

<!-- ANNOUNCEMENT -->
<div id="ctl00_Announcement">
    <div class="SystemAlert">
        <div class="SystemAlertText" style="background-color:#e87722;">
            &#9888; Welcome to the Novetus Roblox 2010 Revival Server! Join the community and start building!
        </div>
    </div>
</div>

<!-- BODY -->
<div id="Body">
    <div class="HomeGrid">
        <!-- LEFT COLUMN -->
        <div class="Column1c">
            <!-- Login / Welcome Box -->
            <div class="ShadowedStandardBox">
                <div class="Shadow"></div>
                <div class="Content" style="overflow:hidden; padding: 10px;">
                    <!-- Anonymous state -->
                    <div id="anon-box" style="float:left; width:165px;">
                        <div class="DarkGradientBox" style="padding:12px;">
                            <div class="DGB_Header">Member Login</div>
                            <div class="DGB_Content">
                                <label class="DGB_Label">Username:</label>
                                <input class="DGB_TextBox" id="home-username" type="text" placeholder="Username"/>
                                <label class="DGB_Label">Password:</label>
                                <input class="DGB_TextBox" id="home-password" type="password" placeholder="Password" onkeypress="if(event.key==='Enter') homeLogin()"/>
                                <div id="home-login-error" style="color:#ff6666;font-size:10px;min-height:14px;margin:3px 0;"></div>
                                <a class="DGB_Button" href="#" onclick="homeLogin(); return false;" style="display:block;width:110px;margin:4px auto;">Login</a>
                                <a class="DGB_Button" href="/register.html" style="display:block;width:110px;margin:4px auto;">Register</a>
                                <div style="margin-top:6px;text-align:center;">
                                    <a href="/forgot.html" style="color:#aaa;font-size:10px;font-weight:bold;">Forgot password?</a>
                                </div>
                            </div>
                        </div>
                    </div>
                    <!-- Logged-in state -->
                    <div id="loggedin-box" style="float:left; width:165px; display:none;">
                        <div class="DarkGradientBox" style="padding:12px;">
                            <div class="DGB_Header">Welcome Back!</div>
                            <div class="DGB_Content" style="text-align:center; padding-top:10px;">
                                <div style="font-size:32px; margin-bottom:8px;">&#128100;</div>
                                <div style="color:#ffc080; font-weight:bold; font-size:13px;" id="welcome-name"></div>
                                <div style="color:#aaa; font-size:10px; margin:6px 0;">You are logged in!</div>
                                <a class="DGB_Button" href="/profile.html" style="display:block;width:110px;margin:4px auto;">My Profile</a>
                                <a class="DGB_Button" href="#" onclick="logout(); return false;" style="display:block;width:110px;margin:4px auto;background:linear-gradient(180deg,#888,#555);">Logout</a>
                            </div>
                        </div>
                    </div>

                    <div style="float:right; width:375px;">
                        <div style="background:linear-gradient(135deg, #1a1a5a, #3a3a8a); height:230px; display:flex; align-items:center; justify-content:center; border-radius:4px; color:#fff; text-align:center; padding:20px;">
                            <div>
                                <div style="font-size:48px; margin-bottom:10px;">&#127918;</div>
                                <div style="font-size:18px; font-weight:bold; color:#e87722;">Roblox 2010 Revival</div>
                                <div style="font-size:12px; color:#ccc; margin-top:8px;">Play classic Roblox with the Novetus launcher!</div>
                                <div style="font-size:11px; color:#aaa; margin-top:5px;">The golden era of building games is back.</div>
                            </div>
                        </div>
                    </div>
                </div>
            </div>

            <!-- Featured Games -->
            <div class="ShadowedStandardBox">
                <div class="Shadow"></div>
                <div class="ShadowedStandardBoxHeader">&#127918; Featured Games</div>
                <div class="Content">
                    <div class="GameGrid">
                        <div class="GameCard">
                            <div class="game-placeholder">&#127984;</div>
                            <div class="game-title">Natural Disaster Survival</div>
                            <div class="game-creator">by Stickmasterluke</div>
                        </div>
                        <div class="GameCard">
                            <div class="game-placeholder">&#9876;</div>
                            <div class="game-title">Crossroads</div>
                            <div class="game-creator">by ROBLOX</div>
                        </div>
                        <div class="GameCard">
                            <div class="game-placeholder">&#127956;</div>
                            <div class="game-title">Work at a Pizza Place</div>
                            <div class="game-creator">by Dued1</div>
                        </div>
                        <div class="GameCard">
                            <div class="game-placeholder">&#9940;</div>
                            <div class="game-title">Sword Fighting Tournament</div>
                            <div class="game-creator">by Shedletsky</div>
                        </div>
                    </div>
                </div>
            </div>

            <!-- Recent Forum Posts -->
            <div class="ShadowedStandardBox">
                <div class="Shadow"></div>
                <div class="ShadowedStandardBoxHeader">&#128172; Recent Forum Posts</div>
                <div class="Content" id="recent-posts">
                    <div class="loading">Loading forum posts...</div>
                </div>
            </div>
        </div>

        <!-- RIGHT COLUMN -->
        <div class="Column2c">
            <!-- Sign Up CTA -->
            <div class="ShadowedStandardBox">
                <div class="Shadow"></div>
                <div class="Content" style="text-align:center; padding:10px;">
                    <div style="font-size:13px; font-weight:bold; color:#1a1a5a; margin-bottom:8px;">Join ROBLOX Today!</div>
                    <a class="SignUpAndPlay" href="/register.html">Sign-Up and Play!</a>
                    <div style="font-size:10px; color:#888; margin-top:6px;">Free to play. Build. Battle. Explore.</div>
                </div>
            </div>

            <!-- Stats Box -->
            <div class="ShadowedStandardBox">
                <div class="Shadow"></div>
                <div class="ShadowedStandardBoxHeader">&#128202; Server Stats</div>
                <div class="Content" id="stats-box">
                    <table style="width:100%; font-size:11px;">
                        <tr>
                            <td style="color:#666; padding:3px 0;">&#128100; Players Online:</td>
                            <td style="font-weight:bold; color:#1a1a5a;" id="stat-online">-</td>
                        </tr>
                        <tr>
                            <td style="color:#666; padding:3px 0;">&#128101; Total Members:</td>
                            <td style="font-weight:bold; color:#1a1a5a;" id="stat-members">-</td>
                        </tr>
                        <tr>
                            <td style="color:#666; padding:3px 0;">&#127918; Active Games:</td>
                            <td style="font-weight:bold; color:#1a1a5a;">12</td>
                        </tr>
                        <tr>
                            <td style="color:#666; padding:3px 0;">&#128172; Forum Posts:</td>
                            <td style="font-weight:bold; color:#1a1a5a;" id="stat-posts">-</td>
                        </tr>
                    </table>
                </div>
            </div>

            <!-- Quick Links -->
            <div class="ShadowedStandardBox">
                <div class="Shadow"></div>
                <div class="ShadowedStandardBoxHeader">&#128279; Quick Links</div>
                <div class="Content">
                    <ul style="list-style:none; font-size:11px; line-height:2;">
                        <li><a href="/studio.html" style="color:#1a1a5a; text-decoration:none;">&#127981; Download Roblox Studio 2010</a></li>
                        <li><a href="https://bitl.itch.io/novetus" target="_blank" style="color:#1a1a5a; text-decoration:none;">&#128640; Download Novetus Launcher</a></li>
                        <li><a href="/forum.html" style="color:#1a1a5a; text-decoration:none;">&#128172; Community Forum</a></li>
                        <li><a href="/assets.html" style="color:#1a1a5a; text-decoration:none;">&#128230; Asset Browser</a></li>
                        <li><a href="/help.html" style="color:#1a1a5a; text-decoration:none;">&#10067; Help &amp; FAQ</a></li>
                    </ul>
                </div>
            </div>

            <!-- Novetus Info -->
            <div class="ShadowedStandardBox">
                <div class="Shadow"></div>
                <div class="ShadowedStandardBoxHeader">&#128640; About Novetus</div>
                <div class="Content">
                    <p style="font-size:10px; color:#555; line-height:1.6;">
                        Novetus is a multi-version ROBLOX client launcher that lets you play classic ROBLOX from 2007 to 2016.
                        This server is configured for the 2010 experience.
                    </p>
                    <div style="margin-top:8px; text-align:center;">
                        <a href="https://bitl.itch.io/novetus" target="_blank" class="btn-orange" style="font-size:10px;">Download Novetus</a>
                    </div>
                </div>
            </div>
        </div>
    </div>
</div>

<!-- FOOTER -->
<div id="Footer">
    <div style="width:900px; margin:0 auto;">
        <div style="margin-bottom:8px;">
            <a href="/">Home</a> |
            <a href="/games.html">Games</a> |
            <a href="/catalog.html">Catalog</a> |
            <a href="/forum.html">Forum</a> |
            <a href="/studio.html">Studio</a> |
            <a href="/help.html">Help</a> |
            <a href="/parents.html">Parents</a>
        </div>
        <div>&copy; 2010 ROBLOX Corporation. Novetus Revival Server.</div>
        <div style="margin-top:4px; color:#666; font-size:9px;">
            This is an unofficial fan revival server. Not affiliated with Roblox Corporation.
        </div>
    </div>
</div>

</div><!-- /MasterContainer -->

<script>
    // Auth state management
    function getToken() { return localStorage.getItem('rbx_token'); }
    function getUsername() { return localStorage.getItem('rbx_username'); }

    function checkAuth() {
        const token = getToken();
        const username = getUsername();
        if (token && username) {
            document.getElementById('anon-box').style.display = 'none';
            document.getElementById('loggedin-box').style.display = 'block';
            document.getElementById('welcome-name').textContent = username;
            document.getElementById('auth-links').style.display = 'none';
            document.getElementById('logged-in-links').style.display = 'inline';
            document.getElementById('nav-username').textContent = username;
        }
    }

    async function homeLogin() {
        const username = document.getElementById('home-username').value.trim();
        const password = document.getElementById('home-password').value;
        const errEl = document.getElementById('home-login-error');
        errEl.textContent = '';
        if (!username || !password) { errEl.textContent = 'Enter username and password.'; return; }
        try {
            const r = await fetch('/api/auth/login', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ username, password })
            });
            const data = await r.json();
            if (!r.ok) { errEl.textContent = data.error || 'Login failed.'; return; }
            localStorage.setItem('rbx_token', data.token);
            localStorage.setItem('rbx_username', data.username);
            localStorage.setItem('rbx_userId', data.userId);
            checkAuth();
        } catch(e) {
            errEl.textContent = 'Server error. Try again.';
        }
    }

    function logout() {
        localStorage.removeItem('rbx_token');
        localStorage.removeItem('rbx_username');
        localStorage.removeItem('rbx_userId');
        location.reload();
    }

    // Load recent forum posts
    async function loadRecentPosts() {
        try {
            const r = await fetch('/api/forum/categories');
            const cats = await r.json();
            const el = document.getElementById('recent-posts');
            if (!cats.length) { el.innerHTML = '<p style="color:#888;font-size:11px;">No posts yet.</p>'; return; }
            let html = '<table style="width:100%;font-size:11px;border-collapse:collapse;">';
            for (const cat of cats.slice(0, 4)) {
                if (cat.lastThread) {
                    html += `<tr style="border-bottom:1px solid #eee;">
                        <td style="padding:5px 4px; width:20px; font-size:16px;">&#128172;</td>
                        <td style="padding:5px 4px;">
                            <a href="/forum.html?cat=${cat.id}" style="color:#1a1a5a;font-weight:bold;text-decoration:none;">${escHtml(cat.lastThread.title)}</a>
                            <div style="color:#888;font-size:10px;">in ${escHtml(cat.name)} &bull; by ${escHtml(cat.lastThread.authorName)}</div>
                        </td>
                    </tr>`;
                }
            }
            html += '</table>';
            html += '<div style="text-align:right; margin-top:6px;"><a href="/forum.html" style="color:#e87722;font-size:11px;text-decoration:none;">View all forums &raquo;</a></div>';
            el.innerHTML = html;
        } catch(e) {
            document.getElementById('recent-posts').innerHTML = '<p style="color:#888;font-size:11px;">Could not load posts.</p>';
        }
    }

    // Load stats
    async function loadStats() {
        try {
            const r = await fetch('/api/forum/categories');
            const cats = await r.json();
            const totalPosts = cats.reduce((a, c) => a + c.postCount, 0);
            document.getElementById('stat-posts').textContent = totalPosts.toLocaleString();
        } catch(e) {}
        // Simulated for now
        document.getElementById('stat-online').textContent = '1';
        document.getElementById('stat-members').textContent = '...';
        // Could call a real stats endpoint
    }

    function escHtml(s) {
        return String(s).replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;');
    }

    checkAuth();
    loadRecentPosts();
    loadStats();
</script>
</body>
</html>
