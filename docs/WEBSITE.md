# meowtown.app

The website lives in `site/` and is built from `tools/build_site.py` (edit the script, then run `python3 tools/build_site.py`). GitHub Pages publishes it on every push to main that touches `site/` (`.github/workflows/site.yml`).

## Pages

- `/` home: what Meowtown is, four features, kind by design.
- `/privacy/` privacy policy. The App Store listing links here. Keep it true to the app: update it in the same change as anything that alters what data the app uses.
- `/support/` support and common questions. The App Store listing links here.
- `/join#<code>` branded invites. The app shares `https://meowtown.app/join#<code>` (`InviteLink` in MeowtownCore). The page checks the code and forwards to `https://www.icloud.com/share/<code>`, which opens Meowtown to accept. The code is after the #, so it never reaches the server.

## One-time setup (Alvin)

1. Buy `meowtown.app` (for example at Cloudflare or Namecheap). `.app` addresses only work over HTTPS, which GitHub Pages provides.
2. GitHub: the Meowtown repo > Settings > Pages > Build and deployment > Source: GitHub Actions.
3. Same page: Custom domain `meowtown.app`, Save. Tick Enforce HTTPS once it's offered (it can take up to a day).
4. At the registrar, add DNS records for `meowtown.app`:
   - A records: 185.199.108.153, 185.199.109.153, 185.199.110.153, 185.199.111.153
   - AAAA records: 2606:50c0:8000::153, 2606:50c0:8001::153, 2606:50c0:8002::153, 2606:50c0:8003::153
   - CNAME `www` to `lohver.github.io`
5. Set up the support address (`hello@meowtown.app`), for example with your registrar's email forwarding. To use a different address, change `SUPPORT` in `tools/build_site.py`.

## Later (paid developer account)

Universal links, so a tap on meowtown.app/join opens Meowtown directly without the iCloud step: add `site/.well-known/apple-app-site-association` with the Team ID, and the Associated Domains entitlement `applinks:meowtown.app`.
