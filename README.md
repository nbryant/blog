# nathanbryant.com

My personal site. [Hugo](https://gohugo.io) with a small in-repo theme (no JavaScript), deployed to GitHub Pages on every push to `main`.

## Write a post

```sh
hugo new posts/my-post-title/index.md
hugo server -D
```

The first command creates a draft from `archetypes/posts/index.md`. The second previews the site at http://localhost:1313, drafts included.

Each post is a folder: `index.md` plus any images, and an optional `cover.png` (1200×630) for the social preview card.

To publish: set `draft: false`, check `date`, commit, push. The site deploys in about a minute.

No local setup? Edit or add files directly on github.com; the deploy runs the same way.

## Where things live

| What | Where |
|---|---|
| Site settings, menu, social links, reply email | `hugo.toml` |
| Home page intro | `content/_index.md` |
| About page | `content/about.md` |
| Posts | `content/posts/<slug>/index.md` |
| New-post template | `archetypes/posts/index.md` |
| Layout and styles | `layouts/`, `assets/css/main.css` |
| Default social image, favicon | `static/` |
| Analytics snippet (optional) | `layouts/_partials/analytics.html` |
| Deploy | `.github/workflows/deploy.yml` |

Feeds: `/index.xml` (all posts, full text) and `/tags/<tag>/index.xml`.
