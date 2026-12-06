# meowtown.app

The website lives in `site/` and is built from `tools/build_site.py` (edit the script, then run `python3 tools/build_site.py`). Cloudflare Pages publishes `site/` on every push to main, straight from the repo (public or private). `site/_headers` sets security headers, including no referrer, so nothing about an invite leaks to other sites.

## Pages

- `/` home: what Meowtown is, four features, kind by design.
- `/privacy/` privacy policy. The App Store listing links here. Keep it true to the app: update it in the same change as anything that alters what data the app uses.
- `/support/` support and common questions. The App Store listing links here.
- `/join#<code>` branded invites. The app shares `https://meowtown.app/join#<code>` (`InviteLink` in MeowtownCore). The page checks the code and forwards to `https://www.icloud.com/share/<code>`, which opens Meowtown to accept. The code is after the #, so it never reaches the server.

## One-time setup (Alvin)

The domain is registered at Cloudflare, so DNS is handled there automatically.

1. In the Cloudflare dashboard: Workers & Pages > Create > Pages > Connect to Git. Allow Cloudflare to see the lohver/Meowtown repo.
2. Production branch: `main`. Framework preset: None. Build command: leave empty. Build output directory: `site`. Save and Deploy.
3. In the new project: Custom domains > Set up a custom domain > `meowtown.app`. Add `www.meowtown.app` too. Cloudflare adds the DNS records and HTTPS itself.
4. Set up the support address (`hello@meowtown.app`) with Cloudflare Email Routing (Email > Email Routing), forwarding to your own inbox. To use a different address, change `SUPPORT` in `tools/build_site.py`.

## Later (paid developer account)

Universal links, so a tap on meowtown.app/join opens Meowtown directly without the iCloud step: add `site/.well-known/apple-app-site-association` with the Team ID, and the Associated Domains entitlement `applinks:meowtown.app`.
