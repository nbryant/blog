# AGENTS.md

Nathan's personal blog: a Hugo site with a small in-repo theme, deployed to GitHub Pages by `.github/workflows/deploy.yml` on every push to `main`. `README.md` covers writing and publishing a post.

## Commands

```sh
hugo server -D                          # preview at http://localhost:1313, drafts included
hugo --gc --minify --panicOnWarning     # what CI builds; must pass before a push
```

Install Hugo with `brew install hugo`. Keep `HUGO_VERSION` in the workflow in step with the local version.

## Infrastructure

`infra/` holds the domain's DNS in OpenTofu on AWS (see `infra/README.md`). Run `tofu fmt`, `validate` and `tofu test` there after a change. Never run `tofu apply`, and never create AWS credentials: Nathan applies.

## Rules

- The site may be served from a subpath (`https://nbryant.github.io/blog/`) until the custom domain is live. Never hardcode a root-relative link (`/about/`): use `relURL`, `.RelPermalink` or `site.Home.RelPermalink` in layouts, and `{{< relref "/about" >}}` in content.
- No JavaScript on pages and no tracking beyond the optional analytics partial.
- Posts are Nathan's own writing. Don't rewrite his prose unless he asks; fix typos and broken markup only.

## Tracking work

Work is tracked in [GitHub milestones](https://github.com/nbryant/blog/milestones) and issues, as in nbryant/agent-harness. Reference the issue a PR or commit closes (`Closes #3`).
