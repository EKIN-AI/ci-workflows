# ci-workflows

Shared GitHub Actions workflows for every Ekin repo. No secrets live here.

| Workflow | What it does |
|----------|--------------|
| `ai-review.yml` | On each PR: a Claude code review and a Claude security review (`/security-review`), as inline comments plus a summary. Skips drafts, bots and fork PRs. Skips with a warning if the repo has no Claude key. |
| `security-scans.yml` | gitleaks (secrets in the PR's commits), Semgrep (SAST), Trivy (vulnerable dependencies; Helm, Dockerfile, k8s and Terraform misconfigurations). A HIGH or CRITICAL finding fails the job. |

Dependabot alerts, security fixes and a generated `dependabot.yml` cover dependency audit between PRs.
CodeQL is left out because code scanning on private repos needs GitHub Advanced Security, which the Free plan lacks.

## Wire a repo

```bash
scripts/wire-repo.sh ~/projects/<repo>
```

It writes `.github/workflows/security.yml` (from `templates/`) and `.github/dependabot.yml`, and turns on Dependabot alerts and security fixes. Review, commit and open a PR yourself.

Then add one Claude secret to the repo (organization secrets don't reach private repos on the Free plan):

```bash
gh secret set ANTHROPIC_API_KEY --repo <owner>/<repo>          # paste the key when asked
# or, to bill a Claude subscription: claude setup-token, then
gh secret set CLAUDE_CODE_OAUTH_TOKEN --repo <owner>/<repo>
```

## Versioning

Callers pin `@v1`. Move the `v1` tag only for compatible changes; breaking changes get `v2`.
Third-party actions with a history of tag hijacks (trivy-action) are pinned by commit.
