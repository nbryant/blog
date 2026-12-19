# AGENTS.md

Nathan's personal blog: a Hugo site with a small in-repo theme, deployed to GitHub Pages by `.github/workflows/deploy.yml` on every push to `main`. `README.md` covers writing and publishing a post.

## Commands

```sh
hugo server -D
hugo --gc --minify --panicOnWarning
```

`hugo server -D` previews at http://localhost:1313, drafts included. The second command is what CI builds; it must pass before a push. Don't put `#` comments in shell blocks meant for copy-paste: Nathan's interactive zsh passes them to the command as arguments.

Install Hugo with `brew install hugo`. Keep `HUGO_VERSION` in the workflow in step with the local version.

## Infrastructure

`infra/` holds the domain's DNS in OpenTofu on AWS, following the platform contract in nbryant/personal-infra (`PLATFORM.md`); see `infra/README.md`. Run `tofu fmt`, `validate` and `tofu test` there after a change.

- The platform owns the state bucket, admin access, the `claude-agent` role, `agent-guardrails` and the GitHub OIDC provider. Refer to them by name; never add blog resources to personal-infra.
- `infra/bootstrap` creates IAM, so only Nathan applies it, with `admin`. An agent may plan it read-only with the `claude-agent` profile.
- Never run `tofu apply` without showing Nathan the plan and getting his OK. Never use the `root` or `admin` profiles or the harness roles and users, and never create AWS credentials.
- Keep the account ID, secrets and tfvars with real values out of the repo.

## Rules

- The site may be served from a subpath (`https://nbryant.github.io/blog/`) until the custom domain is live. Never hardcode a root-relative link (`/about/`): use `relURL`, `.RelPermalink` or `site.Home.RelPermalink` in layouts, and `{{< relref "/about" >}}` in content.
- No JavaScript on pages and no tracking beyond the optional analytics partial.
- Posts are Nathan's own writing. Don't rewrite his prose unless he asks; fix typos and broken markup only.

## Tracking work

Work is tracked in [GitHub milestones](https://github.com/nbryant/blog/milestones) and issues, as in nbryant/agent-harness. Reference the issue a PR or commit closes (`Closes #3`).
