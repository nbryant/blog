# infra: DNS for the blog, in OpenTofu on AWS

The domain is registered at GoDaddy (bought as an aftermarket resale, delivered there on 2026-12-19) until the registration moves to Route 53 (issue #10). Its nameservers point at a Route 53 hosted zone that lives here. GitHub Pages serves the site.

| Stack | What it holds | State | Applied by |
| --- | --- | --- | --- |
| `bootstrap/` | Route 53 hosted zone, IAM role `blog-dns` | local, gitignored | Nathan, with the `admin` profile |
| `dns/` | Records: apex A/AAAA and CAA, `www` CNAME, GitHub Pages verification TXT | the account's shared `nbryant-tfstate` bucket, `blog/dns/terraform.tfstate`, native lock file | the `blog-dns` role |

The `blog-dns` role can change records in this one zone and read and write `blog/dns/*` in the shared state bucket, and nothing else. There is no IAM user and no access key: you assume the role from your own short-lived `aws login` session.

The account-wide pieces this relies on (the `admin` and `claude-agent` profiles, the shared state bucket, the `agent-guardrails` policy, the GitHub OIDC provider) come from a separate private platform repo and are referenced only by name. `agent_assumable` (default `true`, at Nathan's request) lets coding agents assume `blog-dns` through the view-only `claude-agent` role: it tags the role `agent-assumable` and attaches the platform's `agent-guardrails`. Agents plan `dns/` and apply only after Nathan OKs the plan. To remove agent access, apply bootstrap with `-var agent_assumable=false`.

Costs: the hosted zone is $0.50/month plus a few cents for queries.

## Prerequisites

```sh
brew install opentofu awscli
aws login --profile admin
```

`aws login` opens a browser to sign in as your admin IAM user.

### Credentials for tofu

The AWS provider can't use an `aws login` session, directly or through `source_profile` (checked 2026-12-18: it fails with "failed to load assume role ... of profile admin"). So let the CLI resolve the profile and hand tofu plain temporary credentials, and pass an empty profile:

```sh
eval "$(aws configure export-credentials --profile <profile> --format env)"
```

## 1. Bootstrap (once, and again only when the role's permissions change)

```sh
cd infra/bootstrap
eval "$(aws configure export-credentials --profile admin --format env)"
tofu init
tofu plan -var aws_profile= -out=plan.tfplan
tofu apply plan.tfplan
rm plan.tfplan
tofu output name_servers
tofu output -raw aws_config_profile >> ~/.aws/config
```

On a fresh account the plan should show 4 to add: the zone, the role, its inline policy and the guardrails attachment. Set the name servers it outputs at GoDaddy (see "Nameservers" below). Delete each saved plan after applying it: an old `plan.tfplan` fails later with "Saved plan is stale".

The appended profile looks like this (your account ID fills in the ARN). With agent access on, it chains from `claude-agent`, as PLATFORM.md prescribes; if a `[profile blog-dns]` section is already there, edit it instead of appending a second one:

```ini
[profile blog-dns]
role_arn = arn:aws:iam::<account>:role/blog/blog-dns
source_profile = claude-agent
role_session_name = blog-dns
region = us-east-1
```

Check it: `aws sts get-caller-identity --profile blog-dns` should show `assumed-role/blog-dns/...`.

The bootstrap state stays on this Mac (`infra/bootstrap/terraform.tfstate`, gitignored) so the account ID isn't published in this public repo. The zone has `prevent_destroy`. If the state file is ever lost, rebuild it with `tofu import` (zone ID from `aws route53 list-hosted-zones`, role by name).

## 2. Records

```sh
cd infra/dns
eval "$(aws configure export-credentials --profile blog-dns --format env)"
tofu init
tofu plan -out=plan.tfplan
tofu apply plan.tfplan
rm plan.tfplan
tofu output -raw check
```

The plan should show 4 to add: apex A, apex AAAA, the `www` CNAME and CAA. The last command prints `dig` commands to confirm the records resolve.

### GitHub Pages domain verification

GitHub → your Settings → Pages → Add a verified domain → `nathanbryant.com` shows a TXT value. Put it in a gitignored `infra/dns/challenge.auto.tfvars`:

```hcl
github_pages_challenge = "<value from GitHub>"
```

(It isn't secret, since it's public in DNS. It's gitignored only because it's per account.) Plan and apply again, then click Verify in GitHub.

## Nameservers at GoDaddy

GoDaddy → **My Products** → `nathanbryant.com` → **DNS** → **Nameservers** → **Change nameservers** → **I'll use my own nameservers** → enter the four `name_servers` (without the trailing dot) → **Save**. GoDaddy warns that its own DNS records will stop working; that's expected, since Route 53 serves them from then on. Propagation can take up to 48 hours, usually under one. Check with `dig +short NS nathanbryant.com`.

## CI

`.github/workflows/infra.yml` runs `tofu fmt -check`, `validate` and `tofu test` (mocked AWS provider, no credentials) on every change under `infra/`. It never plans or applies against AWS. To let CI apply later, see the commented GitHub OIDC trust in `bootstrap/main.tf`.

## Later: move the registration to Route 53

Once GoDaddy allows a transfer (check its earliest transfer date; a 60-day lock may follow the change of owner), the registration can move from GoDaddy to Route 53 Domains and be managed in `bootstrap/` with `aws_route53domains_registered_domain`. The name servers stay on this Route 53 zone throughout, so the move needs no DNS changes and causes no downtime. Steps are in issue #10.
