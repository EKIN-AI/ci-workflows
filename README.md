# ci-workflows

Shared GitHub Actions workflows for every Ekin repo. No secrets live here.

| Workflow | What it does |
|----------|--------------|
| `ai-review.yml` | A Claude code review and a Claude security review (`/security-review`), as inline comments plus a summary. Runs when a PR is opened ready or marked ready for review, or when the `ai-review` label is added (then removed, so it can be re-added). Skips drafts, docs-only PRs, bots and forks, and skips with a warning if the repo has no Claude key. |
| `security-scans.yml` | gitleaks (secrets in the PR's commits), Semgrep (SAST), Trivy (vulnerable dependencies; Helm, Dockerfile, k8s and Terraform misconfigurations). A HIGH or CRITICAL finding fails the job. |

Dependabot alerts, security fixes and a generated `dependabot.yml` cover dependency audit between PRs.
CodeQL is left out because code scanning on private repos needs GitHub Advanced Security, which the Free plan lacks.

## Wire a repo

```bash
scripts/wire-repo.sh ~/projects/<repo>
```

It writes `.github/workflows/security.yml` and `ai-review.yml` (from `templates/`), creates the `ai-review` label and `.github/dependabot.yml`, and turns on Dependabot alerts and security fixes. Review, commit and open a PR yourself.

Then add one Claude secret to the repo (organization secrets don't reach private repos on the Free plan).

## The Claude identity

- **Auth (default):** `CLAUDE_CODE_OAUTH_TOKEN`, made with `claude setup-token`. Reviews use your Claude subscription's limits, so there is no extra bill, but they share the quota you code with. The token is a long-lived login for your subscription: keep it only in repo secrets, and revoke it from your Claude account settings if it leaks. `ANTHROPIC_API_KEY` from a spend-capped Console workspace still works if you ever want reviews billed separately.
- **GitHub side:** the review runs as the workflow's own `GITHUB_TOKEN` (no GitHub App, no personal token), limited to `contents: read` and `pull-requests: write` on that one repo, for that one run. Claude may only read files, read the PR diff and post PR comments; editing, pushing, web access and other shell commands are blocked. Fork PRs never get the token.

```bash
claude setup-token                                              # once, prints the token
gh secret set CLAUDE_CODE_OAUTH_TOKEN --repo <owner>/<repo>     # paste it when asked
```

## Versioning

Callers pin `@v1`. Move the `v1` tag only for compatible changes; breaking changes get `v2`.
Third-party actions with a history of tag hijacks (trivy-action) are pinned by commit.
