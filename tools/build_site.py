# Builds the meowtown.app pages from one header and footer. Run from the repo root: python3 tools/build_site.py
import os, re, sys
# --review DIR builds a copy with relative links and explicit index.html, for previewing without the domain.
REVIEW = sys.argv[sys.argv.index("--review") + 1] if "--review" in sys.argv else None
SUPPORT = "hello@meowtown.app"   # Alvin: change here if the support address is different
INSTAGRAM = "https://www.instagram.com/meowtown.app/"
ROOT = REVIEW or os.path.join(os.path.dirname(__file__), "..", "site")

# ---------- Pixel sprites, drawn from the game's own sprite grids (MeowtownCore SpriteGrids) ----------
SIT = [".........o....o..","........obo..obo.","........obboobbo.","........obbssbbo.","........obebbebo.","........obbcpcbo.","........obbccbbo.",".......obbbbbbo..","......obbsbbcco..","......obsbbbcco..",".o...obbsbbbcco..","oso..obsbbbbcco..","obo..obbbbbbcco..","oso..obbbbbbcbo..",".obsbocccbbbcbco.","...oo.oooooooooo."]
WALK = [".............o....o.","............obo..obo","oo..........obboobbo","oso.........obbbbbbo",".ob.ooooooooobebbebo","..obbsbbsbbbobbcpcbo","...obsbbsbbbobbccbbo","...obbbbbbbbobbbbbo.","...occcccccccbbbbo..","...ooooooooooooooo..","....o.o.....o.o.....","...o...o.....oo.....","..c.....c....cc....."]
WALK_LEGS_B = [".....oo.....oo......","....o..o...o..o.....","...c...c..c...c....."]
SLEEP = ["..............o.........o..",".............obo.......obo.",".............obpooooooopbo.",".....ooooooo.obbbbsbsbbbbo.","...oobsbbsbbsobbbbbsbbbbbo.","..obbsbbsbbsbobobobbbobobo.",".obbbsbbsbbsbobbobbbbbobbo.",".obbbbbbbbbbbokkbbbpbbbkko.","obbbbbbbbbbbbobbccococcbbo.","obbbbbbbbbbbbbobbcccccbbo..","obooooooooooobocccoooccco..","oobsbbsbbsbccoooooooooooo..",".ooooooooooooooo..........."]
COATS = {
  "colin":  dict(o="#3B2A2A", b="#F0A04B", s="#C8702A", c="#FFF7EE", p="#F08AA0", e="#D9661A"),
  "calico": dict(o="#3B2A2A", b="#FFF7EE", s="#E8873A", c="#FFF7EE", p="#F08AA0", e="#3B2A2A"),
  "black":  dict(o="#141114", b="#2B2730", s="#3D3744", c="#3D3744", p="#C9718A", e="#E8D44D"),
  "grey":   dict(o="#2C2C2A", b="#9AA0A8", s="#7D848C", c="#E6E8EA", p="#F08AA0", e="#5C8A3A", k="#F4B6C2"),
}
def _rects(grid, pal, only=None, skip=None, dy=0):
    out = []
    for y, row in enumerate(grid):
        x = 0
        while x < len(row):
            ch = row[x]
            if ch == "." or ch not in pal or (only and ch not in only) or (skip and ch in skip):
                x += 1; continue
            x2 = x
            while x2 + 1 < len(row) and row[x2 + 1] == ch: x2 += 1
            out.append(f'<rect x="{x}" y="{y+dy}" width="{x2-x+1}" height="1" fill="{pal[ch]}"/>')
            x = x2 + 1
    return "".join(out)

def sit_svg(coat, cls, label=None):
    pal = COATS[coat]
    w, h = len(SIT[0]), len(SIT)
    tail_rows = range(10, 15)
    body = [row if i not in tail_rows else "....." + row[5:] for i, row in enumerate(SIT)]
    tail = ["....." if i not in tail_rows else row[:5] for i, row in enumerate(SIT)]
    tail_up = tail[1:] + ["....."]          # the same tail, one pixel higher: a little flick
    # Eyes as in the game and the Reels: an iris pixel, a dark pupil on its inner half and a tiny highlight.
    eye_px = [(x, 4) for x, ch in enumerate(SIT[4]) if ch == "e"]
    eyes_open = "".join(f'<rect x="{x}" y="{y}" width="1" height="1" fill="{pal["e"]}"/><rect x="{x+0.5}" y="{y}" width="0.5" height="1" fill="#3B2A2A"/><rect x="{x}" y="{y}" width="0.34" height="0.34" fill="#FFF6EC"/>' for x, y in eye_px)
    eyes_closed = "".join(f'<rect x="{x}" y="4.5" width="1" height="0.5" fill="{pal["o"]}"/>' for x, ch in enumerate(SIT[4]) if ch == "e")
    a = f'role="img" aria-label="{label}"' if label else 'aria-hidden="true"'
    return (f'<svg class="sprite {cls}" {a} viewBox="0 0 {w} {h}" shape-rendering="crispEdges">'
            f'{_rects(body, pal, skip="e")}'
            f'<g class="tail-a">{_rects(tail, pal)}</g><g class="tail-b">{_rects(tail_up, pal)}</g>'
            f'<g class="eyes-open">{eyes_open}</g><g class="eyes-shut">{eyes_closed}</g></svg>')

def walk_svg(coat, cls):
    pal = COATS[coat]
    w, h = len(WALK[0]), len(WALK)
    top = WALK[:10]
    return (f'<svg class="sprite {cls}" aria-hidden="true" viewBox="0 0 {w} {h}" shape-rendering="crispEdges">'
            f'{_rects(top, pal)}<g class="legs-a">{_rects(WALK[10:], pal, dy=10)}</g>'
            f'<g class="legs-b">{_rects(WALK_LEGS_B, pal, dy=10)}</g></svg>')

def sleep_svg(coat, cls):
    # Curled up asleep: closed curved eyes, blush, a little mouth, paws tucked under the chin, tail round the front.
    pal = COATS[coat]
    ear = [row[:23] + "." * (len(row) - 23) if i < 2 else row for i, row in enumerate(SLEEP)]
    ear_only = ["." * 23 + row[23:] if i < 2 else "." * len(row) for i, row in enumerate(SLEEP)]
    return (f'<svg class="sprite {cls}" aria-hidden="true" viewBox="0 0 {len(SLEEP[0])} {len(SLEEP)}" shape-rendering="crispEdges">'
            f'{_rects(ear, pal)}<g class="ear">{_rects(ear_only, pal)}</g></svg>')

FISH = [(1,5,10,6,"#2F5F7A"),(2,6,8,4,"#6FB7E0"),(11,4,3,8,"#2F5F7A"),(3,7,1,1,"#FFFFFF")]
YARN = [(3,3,10,10,"#D4537E"),(5,5,3,3,"#F4C0D1"),(8,9,4,1,"#993556"),(12,12,3,1,"#D4537E")]
GIFT = [(3,6,10,8,"#5B8DEF"),(3,6,10,2,"#2F5FB3"),(7,6,2,8,"#F2C14E"),(5,3,2,3,"#F2C14E"),(9,3,2,3,"#F2C14E")]
HEART = [(2,4,4,4,"#E24B4A"),(10,4,4,4,"#E24B4A"),(2,6,12,4,"#E24B4A"),(4,10,8,2,"#E24B4A"),(6,12,4,2,"#E24B4A"),(4,5,2,2,"#F4C0D1")]
def icon(rects, cls, label=None):
    a = f'role="img" aria-label="{label}"' if label else 'aria-hidden="true"'
    body = "".join(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{c}"/>' for x, y, w, h, c in rects)
    return f'<svg class="sprite {cls}" {a} viewBox="0 0 16 16" shape-rendering="crispEdges">{body}</svg>'

def page(path, title, description, body, robots=True):
    head = f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{title}</title>
<meta name="description" content="{description}">
{'' if robots else '<meta name="robots" content="noindex">'}
<meta property="og:title" content="{title}">
<meta property="og:description" content="{description}">
<meta property="og:image" content="https://meowtown.app/img/colin.png">
<link rel="icon" href="/favicon.png">
<link rel="apple-touch-icon" href="/apple-touch-icon.png">
<link rel="stylesheet" href="/style.css">
</head>
<body>
<div class="wrap">
<header class="site">
<a class="brand" href="/"><img src="/favicon.png" alt="" width="44" height="44">Meowtown</a>
<nav class="site" aria-label="Main">
<a href="/support/">Support</a>
<a href="/privacy/">Privacy</a>
<a href="{INSTAGRAM}">Instagram</a>
</nav>
</header>
<main>
'''
    foot = f'''</main>
<footer class="site">
<span>Made in Singapore, with help from Colin the ginger cat.</span>
<nav aria-label="Footer"><a href="/support/">Support</a><a href="/privacy/">Privacy</a><a href="mailto:{SUPPORT}">{SUPPORT}</a></nav>
</footer>
</div>
</body>
</html>
'''
    html = head + body + foot
    if REVIEW:
        up = "../" * path.count("/")
        def fix(m):
            attr, url = m.group(1), m.group(2)
            if url.startswith("//"): return m.group(0)
            url = url[1:]
            if url == "" or url.endswith("/"): url += "index.html"
            return f'{attr}="{up}{url}"'
        html = re.sub(r'(href|src)="(/[^"]*)"', fix, html)
    full = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    open(full, "w").write(html)

page("index.html", "Meowtown: walk, and your cat explores",
 "A cosy pixel-art cat game for iOS, powered by walking. Your steps send your kitten exploring, friends' cats visit, and you build a town together.",
f"""<section class="hero">
<div class="hero-text">
<h1>Walk, and your cat explores.</h1>
<p class="lead">Meowtown is a cosy pixel-art cat game for iOS. Your steps send your kitten out exploring and home again with little finds. Friends' cats drop by to visit, and together you build a town.</p>
<div class="actions">
<a class="button" href="{INSTAGRAM}">Follow Colin on Instagram</a>
<span class="soon">Coming soon to the App Store</span>
</div>
</div>
<div class="stage" role="img" aria-label="A kitten walks along a little street. As the step count rises, a fish, a ball of yarn and a surprise gift pop up.">
<div class="sky"><span class="cloud c1"></span><span class="cloud c2"></span><span class="cloud c3"></span></div>
<div class="counter" aria-hidden="true"><span class="count"></span> steps</div>
<div class="pops" aria-hidden="true">
<div class="pop p1">{icon(FISH, "find")}<span>2k fish</span></div>
<div class="pop p2">{icon(YARN, "find")}<span>5k yarn</span></div>
<div class="pop p3">{icon(GIFT, "find")}<span>7k surprise</span></div>
</div>
<div class="street" aria-hidden="true">
<span class="house h1"></span><span class="house h2"></span><span class="house h3"></span>
<span class="tree t1"></span><span class="tree t2"></span>
</div>
<div class="walker" aria-hidden="true">{walk_svg("calico", "walking")}</div>
</div>
</section>

<section class="how" aria-labelledby="how">
<h2 id="how">How it works</h2>
<ol class="steps">
<li><span class="num">1</span><h3>You walk</h3><p>Your iPhone counts your steps, wheelchair pushes or distance, the way it already does.</p></li>
<li><span class="num">2</span><h3>Your kitten explores</h3><p>Every step sends your kitten further out, uncovering new land in your town.</p></li>
<li><span class="num">3</span><h3>Finds come home</h3><p>A fish at 2,000 steps, yarn at 5,000, a surprise at your goal. Every find goes on the shelf.</p></li>
</ol>
</section>

<section class="features" aria-label="What you can do">
<article class="feature">
<div class="pic"><img src="/img/room.png" alt="A pixel living room with a calico kitten sitting on a rug by the window" width="880" height="660">
<span class="zz" aria-hidden="true">z</span></div>
<div><h2>A cosy room of your own</h2><p>Your kitten lives here. Decorate with furniture, wallpaper and everything that comes home from your walks, and build more rooms as you go.</p></div>
</article>
<article class="feature">
<div class="pic"><img src="/img/finds.png" alt="Shelves with a fish, yarn, a leaf, a bell and a flower beside a ginger cat" width="880" height="660">
<span class="sparkle s1" aria-hidden="true"></span><span class="sparkle s2" aria-hidden="true"></span></div>
<div><h2>Finds from every walk</h2><p>Walk a little and your kitten comes home with a fish. Walk a bit more and it's yarn, then a surprise. Rare cats turn up on big walking days.</p></div>
</article>
<article class="feature">
<div class="pic town"><img src="/img/town.png" alt="A pixel town map with friends' houses, trees and clouds still to clear" width="880" height="660">
<span class="fog f1" aria-hidden="true"></span><span class="fog f2" aria-hidden="true"></span></div>
<div><h2>A town you build with friends</h2><p>Your steps clear the clouds and uncover new land. Start projects with friends, like a park or a hawker centre, and chip in together.</p></div>
</article>
<article class="feature">
<div class="pic"><img src="/img/visits.png" alt="A black cat visiting a calico kitten in a cosy living room" width="880" height="660">
<span class="heart" aria-hidden="true">{icon(HEART, "h")}</span></div>
<div><h2>Friends' cats come to visit</h2><p>Invite friends with a link. Their cats drop by, leave little gifts and notes, and sign your guest book.</p></div>
</article>
</section>

<section class="kind">
<div class="kind-cat">{sit_svg("colin", "colin", "Colin, the ginger meownager, blinking")}</div>
<div>
<h2>Kind by design</h2>
<ul>
<li>Made to help walking and running become a habit. Your daily goal starts from how much you already walk, every walk brings something home, and a run sets off the zoomies.</li>
<li>Your steps and health data never leave your phone. Friends see what your cat is up to, never your step count, unless you choose to share it.</li>
<li>No rankings and no leaderboards. It's your walk, at your pace.</li>
<li>Rest days are part of the game. Missing a day never takes anything away.</li>
<li>No ads, no tracking and no accounts to create.</li>
</ul>
</div>
</section>

<section class="sleepy" aria-hidden="true">{sleep_svg("grey", "sleeper")}<span class="z z1">z</span><span class="z z2">z</span><span class="z z3">z</span></section>
<script>
// The hero's step counter: counts a walk up to 7,240 steps, and each find pops up as its milestone passes.
// With Reduce Motion on, it shows the finished walk and stays still.
(function () {{
  var stage = document.querySelector(".stage"), count = document.querySelector(".count");
  if (!stage || !count) return;
  var goal = 7240, still = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  function show(n) {{
    count.textContent = n.toLocaleString("en-GB");
    stage.classList.toggle("got1", n >= 2000);
    stage.classList.toggle("got2", n >= 5000);
    stage.classList.toggle("got3", n >= 7000);
  }}
  if (still) {{ show(goal); return; }}
  var start = null, walk = 9000, rest = 2600;
  function tick(t) {{
    if (start === null) start = t;
    var e = (t - start) % (walk + rest);
    show(Math.min(goal, Math.round(goal * Math.min(1, e / walk))));
    requestAnimationFrame(tick);
  }}
  requestAnimationFrame(tick);
}})();
</script>
""")

page("privacy/index.html", "Privacy policy: Meowtown",
 "How Meowtown handles your information: your steps stay on your phone, there are no accounts, no ads and no tracking.",
f'''<article class="page narrow">
<h1>Privacy policy</h1>
<p class="updated">Last updated 6 December 2026</p>
<div class="card">
<p><strong>In short:</strong> Meowtown doesn't collect your personal information. Your steps and health data stay on your iPhone. There are no accounts, no ads, no analytics and no tracking. Friends features use your own iCloud account through Apple, and you can delete everything from the app.</p>
</div>

<h2>Steps and health data</h2>
<p>With your permission, Meowtown reads your steps, wheelchair pushes and walking distance from Apple Health. This is how your cat explores. Meowtown only reads this data: it never writes to Health.</p>
<p>Your health data stays on your iPhone. It's never sent to us, never shared with friends and never used for advertising. You can turn access off at any time in the Health app: tap your picture, then Apps, then Meowtown.</p>

<h2>What friends can see</h2>
<p>If you add friends, they can see your cat's name, how your cat looks, what your cat is doing (at home, asleep or visiting), the name you chose for friends to see, your room and your town. They can see your step count only if you turn that on in Settings, and you can turn it off again.</p>
<p>This information, and the gifts and notes you send, is stored in your own iCloud account using Apple's CloudKit, and shared only with friends who joined through an invite link you sent. We can't read your private iCloud data. You can remove or block any friend at any time.</p>

<h2>Invite links</h2>
<p>Invite links look like meowtown.app/join followed by a code. The code is after a # sign, which browsers never send to our website, so the website never learns who invited whom. The page simply passes your friend on to Apple's iCloud to accept the invite.</p>

<h2>Seasonal events</h2>
<p>The app may download new seasonal event content from our public CloudKit database. This sends nothing about you.</p>

<h2>Photos and camera</h2>
<p>If you take a photo with your cat, the camera is used only while you take it, and the photo is saved to your photo library only when you choose to save it. Photos are never uploaded.</p>

<h2>Notifications</h2>
<p>Notifications about finds, visits and events are created on your phone. Apple may send a silent message to wake the app when a friend's cat visits, so friends stay up to date. You can change notifications in the app or in your iPhone's Settings.</p>

<h2>No accounts, ads or tracking</h2>
<p>Meowtown has no sign-up, no ads, no third-party analytics and no tracking across apps or websites. If Apple asks whether you want to share app usage with developers, that sharing is controlled by Apple and you can turn it off in Settings.</p>

<h2>Purchases</h2>
<p>Meowtown may later offer optional looks for your cat and room. Purchases go through the App Store, and we never see your payment details.</p>

<h2>Deleting your data</h2>
<p>In the app, open Me, then Settings, then Account, and choose Delete my account. This deletes your cat's home and everything friends can see from iCloud, removes you from friends' homes, and deletes everything Meowtown saved on your phone. Your steps stay in Apple Health. Deleting the app also removes the data on your phone.</p>

<h2>Children</h2>
<p>Meowtown is suitable for all ages and doesn't collect personal information from anyone, including children.</p>

<h2>This website</h2>
<p>This website is hosted by Cloudflare. Like any web host, Cloudflare handles your IP address to deliver the pages and protect the site from attacks, and may keep it briefly in its logs. Its own privacy policy applies to that. The website sets no cookies, uses no analytics and loads nothing from other sites.</p>

<h2>Changes</h2>
<p>If this policy changes, we'll update the date at the top and explain the change in the app's release notes.</p>

<h2>Contact</h2>
<p>Questions about privacy? Email <a href="mailto:{SUPPORT}">{SUPPORT}</a>.</p>
</article>
''')

page("support/index.html", "Support: Meowtown",
 "Help with Meowtown: steps, friends, rest days, moving to a new phone and deleting your data.",
f'''<article class="page narrow">
<h1>Support</h1>
<p>Something not right, or have an idea? Email <a href="mailto:{SUPPORT}">{SUPPORT}</a> and we'll get back to you. Colin reads everything.</p>

<h2>Common questions</h2>
<details><summary>My steps aren't showing</summary>
<p>Meowtown needs permission to read your steps. Open the Health app, tap your picture, then Apps, then Meowtown, and turn on Steps (and Wheelchair Pushes or Distance if you use them). Then open Meowtown again.</p></details>
<details><summary>How do I add a friend?</summary>
<p>Open Friends and tap Add a friend. Send the link however you like. When your friend taps it, Meowtown opens and you're friends. Friends need to be signed in to iCloud on their iPhone.</p></details>
<details><summary>A friend's link didn't work</summary>
<p>Make sure you're signed in to iCloud in Settings and connected to the internet, then tap the link again. If it still doesn't work, ask your friend to send a fresh link.</p></details>
<details><summary>What happens if I miss a day?</summary>
<p>Nothing is taken away. Rest days are part of Meowtown, and your cat is happy to see you whenever you're back.</p></details>
<details><summary>I missed a seasonal event</summary>
<p>Anything you didn't find comes back when the event returns next year, and you keep everything you found.</p></details>
<details><summary>Can my friends see my steps?</summary>
<p>No, unless you turn on sharing your steps in Settings. Friends see what your cat is doing, never your step count by default.</p></details>
<details><summary>Moving to a new iPhone</summary>
<p>Restore your new iPhone from an iCloud backup or a backup on your computer, and your cat comes with you. Friends stay connected through your iCloud account.</p></details>
<details><summary>How do I delete my data?</summary>
<p>In the app, open Me, then Settings, then Account, and choose Delete my account. This deletes your data from iCloud and from your phone. Your steps stay in Apple Health. See the <a href="/privacy/">privacy policy</a> for details.</p></details>
</article>
''')

page("join.html", "You're invited to Meowtown",
 "A friend invited you to visit their cat in Meowtown.",
'''<section class="join narrow wrap">
<img src="/img/colin.png" alt="" width="200" height="200">
<h1 id="title">Opening your invite</h1>
<p id="message">Taking you to Meowtown. If nothing happens, tap the button below.</p>
<div class="actions">
<a class="button" id="open" href="/">Open the invite</a>
</div>
<p class="soon" id="noapp">Don't have Meowtown yet? It's coming soon to the App Store.</p>
</section>
<script>
// The invite code comes after the #, so it never reaches this website's server.
// A valid code is passed straight on to Apple's iCloud, which opens Meowtown to accept it.
(function () {
  var code = (location.hash || "").slice(1);
  var open = document.getElementById("open");
  if (!/^[A-Za-z0-9_-]{6,120}$/.test(code)) {
    document.getElementById("title").textContent = "This invite link isn't complete";
    document.getElementById("message").textContent = "Ask your friend to send their invite link again.";
    open.textContent = "Go to Meowtown";
    return;
  }
  var target = "https://www.icloud.com/share/" + code;
  open.href = target;
  location.replace(target);
})();
</script>
''', robots=False)

page("404.html", "Page not found: Meowtown", "This page wandered off.",
'''<section class="join narrow wrap">
<img src="/img/colin.png" alt="" width="200" height="200">
<h1>This page wandered off</h1>
<p>Colin looked everywhere. Try the <a href="/">home page</a> instead.</p>
</section>
''', robots=False)
print("built")
