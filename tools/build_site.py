# Builds the meowtown.app pages from one header and footer. Run from the repo root: python3 tools/build_site.py
import os
SUPPORT = "hello@meowtown.app"   # Alvin: change here if the support address is different
INSTAGRAM = "https://www.instagram.com/meowtown.app/"
ROOT = os.path.join(os.path.dirname(__file__), "..", "site")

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
    full = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    open(full, "w").write(head + body + foot)

page("index.html", "Meowtown: walk, and your cat explores",
 "A cosy pixel-art cat game for iPhone, powered by walking. Your steps send your kitten exploring, friends' cats visit, and you build a town together.",
f'''<section class="hero">
<div>
<h1>Walk, and your cat explores.</h1>
<p class="lead">Meowtown is a cosy pixel-art cat game for iPhone. Your steps send your kitten out exploring. She brings home little finds, friends' cats drop by to visit, and together you build a town.</p>
<div class="actions">
<a class="button" href="{INSTAGRAM}">Follow Colin on Instagram</a>
<span class="soon">Coming soon to the App Store</span>
</div>
</div>
<img src="/img/colin.png" alt="Colin, a ginger pixel cat with orange eyes, sitting and looking at you" width="540" height="540">
</section>

<section class="features" aria-label="What you can do">
<article class="feature">
<div class="pic"><img src="/img/room.png" alt="A pixel living room with a calico kitten sitting on a rug by the window" width="880" height="660"></div>
<div><h2>A cosy room of your own</h2><p>Your kitten lives here. Decorate with furniture, wallpaper and the things she finds, and build more rooms as you go.</p></div>
</article>
<article class="feature">
<div class="pic"><img src="/img/finds.png" alt="Shelves with a fish, yarn, a leaf, a bell and a flower beside a ginger cat" width="880" height="660"></div>
<div><h2>Finds from every walk</h2><p>Walk a little and she comes home with a fish. Walk a bit more and it's yarn, then a surprise. Every find goes on her shelf.</p></div>
</article>
<article class="feature">
<div class="pic"><img src="/img/town.png" alt="A pixel town map with friends' houses, trees and clouds still to clear" width="880" height="660"></div>
<div><h2>A town you build with friends</h2><p>Your steps clear the clouds and uncover new land. Start projects with friends, like a park or a hawker centre, and chip in together.</p></div>
</article>
<article class="feature">
<div class="pic"><img src="/img/visits.png" alt="A black cat visiting a calico kitten in her living room" width="880" height="660"></div>
<div><h2>Friends' cats come to visit</h2><p>Invite friends with a link. Their cats drop by, leave little gifts and notes, and sign your guest book.</p></div>
</article>
</section>

<section class="kind">
<h2>Kind by design</h2>
<ul>
<li>Your steps and health data never leave your phone. Friends see what your cat is up to, never your step count, unless you choose to share it.</li>
<li>No rankings and no leaderboards. It's your walk, at your pace.</li>
<li>Rest days are part of the game. Missing a day never takes anything away.</li>
<li>Large text, VoiceOver and Reduce Motion all work, and wheelchair pushes count like steps.</li>
<li>No ads, no tracking and no accounts to create.</li>
</ul>
</section>
''')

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
<p>This website is hosted on GitHub Pages. GitHub may keep standard server logs, such as IP addresses, for security. The website uses no cookies and no analytics.</p>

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
