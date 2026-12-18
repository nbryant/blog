# infra: DNS for the blog, in OpenTofu on AWS

The domain is registered at Spaceship (Namecheap's sister registrar, which sold this premium resale); its nameservers point at a Route 53 hosted zone that lives here. GitHub Pages serves the site.

| Stack | What it holds | State | Applied by |
| --- | --- | --- | --- |
| `bootstrap/` | Route 53 hosted zone, IAM role `blog-dns` | local, gitignored | Nathan, with the `admin` profile |
| `dns/` | Records: apex A/AAAA and CAA, `www` CNAME, GitHub Pages verification TXT | the account's shared `nbryant-tfstate` bucket, `blog/dns/terraform.tfstate`, native lock file | the `blog-dns` role |

The `blog-dns` role can change records in this one zone and read and write `blog/dns/*` in the shared state bucket, and nothing else. There is no IAM user and no access key: you assume the role from your own short-lived `aws login` session.

The account-wide pieces this relies on (the `admin` and `claude-agent` profiles, the shared state bucket, the `agent-guardrails` policy, the GitHub OIDC provider) come from a separate private platform repo and are referenced only by name. Set `agent_assumable = true` in bootstrap to let coding agents apply `dns/` through the `claude-agent` role; the role then carries the platform's guardrails. It's off by default.

Costs: the hosted zone is $0.50/month plus a few cents for queries.

## Prerequisites

```sh
brew install opentofu awscli
aws login --profile admin      # browser sign-in as your admin IAM user
```

## 1. Bootstrap (once)

```sh
cd infra/bootstrap
tofu init
tofu plan -out=plan.tfplan     # check: 1 zone, 1 role + inline policy
tofu apply plan.tfplan
tofu output name_servers       # set these at Spaceship (see "Nameservers" below)
tofu output -raw aws_config_profile >> ~/.aws/config
```

The appended profile looks like this (your account ID fills in the ARN):

```ini
[profile blog-dns]
role_arn = arn:aws:iam::<account>:role/blog/blog-dns
source_profile = admin
role_session_name = blog-dns
region = us-east-1
```

Check it: `aws sts get-caller-identity --profile blog-dns` should show `assumed-role/blog-dns/...`.

The bootstrap state stays on this Mac (`infra/bootstrap/terraform.tfstate`, gitignored) so the account ID isn't published in this public repo. The zone has `prevent_destroy`. If the state file is ever lost, rebuild it with `tofu import` (zone ID from `aws route53 list-hosted-zones`, role by name).

## 2. Records

```sh
cd infra/dns
export AWS_PROFILE=blog-dns
tofu init
tofu plan -out=plan.tfplan
tofu apply plan.tfplan
tofu output -raw check         # dig commands to confirm
```

If tofu can't use the `blog-dns` profile with your `aws login` session (older SDKs don't read login credentials through `source_profile`), let the CLI do the role hop and hand tofu plain temporary credentials instead:

```sh
unset AWS_PROFILE
eval "$(aws configure export-credentials --profile blog-dns --format env)"
```

### GitHub Pages domain verification

GitHub → your Settings → Pages → Add a verified domain → `nathanbryant.com` shows a TXT value. Put it in a gitignored `infra/dns/challenge.auto.tfvars`:

```hcl
github_pages_challenge = "<value from GitHub>"
```

(It isn't secret, since it's public in DNS. It's gitignored only because it's per account.) Plan and apply again, then click Verify in GitHub.

## Nameservers at Spaceship

Domain Manager → `nathanbryant.com` → **Nameservers** → **Custom nameservers** → enter the four `name_servers` (without the trailing dot) → save. Propagation can take up to 48 hours, usually under one. Check with `dig +short NS nathanbryant.com`.

## CI

`.github/workflows/infra.yml` runs `tofu fmt -check`, `validate` and `tofu test` (mocked AWS provider, no credentials) on every change under `infra/`. It never plans or applies against AWS. To let CI apply later, see the commented GitHub OIDC trust in `bootstrap/main.tf`.

## Later: move the registration to Route 53

After ICANN's 60-day lock, the registration can move from Spaceship to Route 53 Domains and be managed here with `aws_route53domains_registered_domain`. The hosted zone doesn't change, so the move needs no DNS changes.
