# ci-workflows

Shared GitHub Actions workflows for every Ekin repo. No secrets live here.

| Workflow | What it does |
|----------|--------------|
| `review-gate.yml` | Merge gate for the **local** Claude review. Passes only when a `claude-review` Task issue for the PR's exact head SHA is closed as completed, and sets the `claude-review` commit status to match. |
| `security-scans.yml` | gitleaks (secrets in the PR's commits), Semgrep (SAST), Trivy (vulnerable dependencies; Helm, Dockerfile, k8s and Terraform misconfigurations). A HIGH or CRITICAL finding fails the job. |
| `a11y-scans.yml` | Accessibility: builds the repo's Storybook and runs axe-core (WCAG 2.0, 2.1 and 2.2, A and AA) on every story in light **and** dark mode. Any violation fails the job (`fail_impact`, default `minor`); tag a story `skip-a11y` only with a written reason. Pages are checked in each repo's own Playwright e2e tests with `@axe-core/playwright`. |

Dependabot alerts, security fixes and a generated `dependabot.yml` cover dependency audit between PRs.
CodeQL is left out because code scanning on private repos needs GitHub Advanced Security, which the Free plan lacks.

## The Claude review runs locally, and each run is a task

Claude reviews run in Claude Code on the developer's machine, not in CI, so no Claude token goes to GitHub.
`/ready-for-pr` runs `/code-review` and `/security-review` on the branch diff, fixes or answers the findings, pushes,
then runs `scripts/ci/claude-review-status.sh <pass|fail> <summary.md>`. Every run becomes its own Task issue labelled
`claude-review`, recording the reviewed SHA, the branch, the PR and the findings. A pass closes it as completed; a fail stays
open and assigned. Older open review tasks on the same branch are closed as superseded. Any later push is a new SHA
without a completed task, so it needs a new review.

**Enforcement:** make `claude-review` (or the `review-gate / gate` job) a required check on `main`. GitHub Free can't do this for private repos
(branch protection and rulesets need GitHub Pro/Team, or a public repo); until then the gate shows red on the PR but does not block the merge.

## Wire a repo

```bash
scripts/wire-repo.sh ~/projects/<repo>
```

It writes `.github/workflows/security.yml` and `review-gate.yml` (plus `a11y.yml` when the repo has a `.storybook` folder; set `A11Y_BUILD` and `A11Y_DIRS` to its Storybook build command and output folders), `scripts/ci/claude-review-status.sh` and `.github/dependabot.yml`, and turns on Dependabot alerts and security fixes. Review, commit and open a PR yourself. Then add the review step to the repo's `/ready-for-pr` command (see the `project-monorepo-setup` skill).

## Versioning

Callers pin `@v1`. Move the `v1` tag only for compatible changes; breaking changes get `v2`.
Third-party actions with a history of tag hijacks (trivy-action) are pinned by commit.
