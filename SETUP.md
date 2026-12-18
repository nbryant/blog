# One-time setup (steps only Nathan can do)

1. **Domain.** `nathanbryant.com` is already registered (at GoDaddy, since 2011). If it's yours, skip buying. If not, pick another and change `baseURL` in `hugo.toml`. Cloudflare Registrar or Porkbun sell at near cost.
2. **Repo.** Create an empty **public** repo `nbryant/blog` (no README). Free GitHub Pages needs a public repo. Then push this code to it.
3. **Pages source.** Repo → Settings → Pages → Source: **GitHub Actions**. The first deploy runs on the next push (or Actions → "Deploy to GitHub Pages" → Run workflow).
4. **Verify the domain** (blocks takeover): GitHub → your Settings → Pages → Add a verified domain → `nathanbryant.com`, then add the TXT record it shows.
5. **DNS** at your registrar:
   - `A` records for `@`: `185.199.108.153`, `185.199.109.153`, `185.199.110.153`, `185.199.111.153`
   - Optional `AAAA` for `@`: `2606:50c0:8000::153`, `2606:50c0:8001::153`, `2606:50c0:8002::153`, `2606:50c0:8003::153`
   - `CNAME` for `www` → `nbryant.github.io`
   - Remove any old `A`/`CNAME` records for `@`/`www` (e.g. registrar parking).
6. **Custom domain.** Repo → Settings → Pages → Custom domain: `nathanbryant.com` → Save. When the certificate is ready, tick **Enforce HTTPS**.
7. **Personalize.** Fill the placeholders in `content/about.md`; set `linkedin` and (optionally) `replyEmail` in `hugo.toml`.
8. **Optional analytics.** Paste a Cloudflare Web Analytics or GoatCounter snippet into `layouts/_partials/analytics.html`.
