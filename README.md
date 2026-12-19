# ci-workflows

Shared GitHub Actions workflows for every Ekin repo. No secrets live here.

| Workflow | What it does |
|----------|--------------|
| `review-gate.yml` | Merge gate for the **local** Claude review. On each PR push it fails, and sets the head commit's `claude-review` status to pending, unless `/ready-for-pr` recorded a passing review for that exact SHA. The local script re-runs it afterwards so it turns green. |
| `security-scans.yml` | gitleaks (secrets in the PR's commits), Semgrep (SAST), Trivy (vulnerable dependencies; Helm, Dockerfile, k8s and Terraform misconfigurations). A HIGH or CRITICAL finding fails the job. |

Dependabot alerts, security fixes and a generated `dependabot.yml` cover dependency audit between PRs.
CodeQL is left out because code scanning on private repos needs GitHub Advanced Security, which the Free plan lacks.

## The Claude review runs locally

Claude reviews run in Claude Code on the developer's machine, not in CI, so no Claude token goes to GitHub.
`/ready-for-pr` runs `/code-review` and `/security-review` on the branch diff, fixes or answers the findings, pushes,
then runs `scripts/ci/claude-review-status.sh <success|failure> <summary.md>`. That posts the summary as a PR comment and
sets the `claude-review` commit status on the reviewed SHA. Any later push is a new SHA without that status, so it needs a new review.

**Enforcement:** make `claude-review` a required status check on `main`. GitHub Free can't do this for private repos
(branch protection and rulesets need GitHub Pro/Team, or a public repo); until then the gate shows red on the PR but does not block the merge.

## Wire a repo

```bash
scripts/wire-repo.sh ~/projects/<repo>
```

It writes `.github/workflows/security.yml` and `review-gate.yml`, `scripts/ci/claude-review-status.sh` and `.github/dependabot.yml`, and turns on Dependabot alerts and security fixes. Review, commit and open a PR yourself. Then add the review step to the repo's `/ready-for-pr` command (see the `project-monorepo-setup` skill).

## Versioning

Callers pin `@v1`. Move the `v1` tag only for compatible changes; breaking changes get `v2`.
Third-party actions with a history of tag hijacks (trivy-action) are pinned by commit.
