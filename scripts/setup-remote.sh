#!/usr/bin/env bash
# One-shot, idempotent remote configuration for DemoFirmware-CICD.
#
# Prerequisites: gh CLI authenticated with admin permissions on the target
# account/org (gh auth login). Run from the repository root.
#
# What it does:
#   1. creates the GitHub repository (public) and pushes main
#   2. replaces the __GH_OWNER__ placeholder with the real owner and commits
#   3. creates and pushes the develop branch
#   4. creates the label set (type/*, priority/*, security)
#   5. sets the repository variables (YOCTO_RUNNER_LABEL, YOCTO_IMAGE, SIGNING_METHOD)
#   6. enables Dependabot alerts + security updates and Private Vulnerability
#      Reporting; tries to enable secret scanning + push protection
#   7. creates the four branch rulesets (main, develop, release/*, naming)
#   8. repository hygiene settings (merge methods, delete branch on merge, ...)
set -euo pipefail

REPO_NAME="DemoFirmware-CICD"

command -v gh >/dev/null || { echo "gh CLI not found" >&2; exit 1; }
gh auth status >/dev/null || { echo "run 'gh auth login' first" >&2; exit 1; }

OWNER="${GH_OWNER:-$(gh api user --jq .login)}"
FULL="$OWNER/$REPO_NAME"
echo "==> Configuring $FULL"

# --- 1. repository ----------------------------------------------------------
if gh repo view "$FULL" >/dev/null 2>&1; then
    echo "==> Repository already exists"
else
    echo "==> Creating repository (public: rulesets, PVR, CodeQL and secret"
    echo "    scanning are available on public repos on every plan)"
    gh repo create "$FULL" --public \
        --description "Reference repo: CRA-compliant source lifecycle management for an embedded Linux firmware (Yocto/BitBake)" \
        --disable-wiki
fi

if ! git remote get-url origin >/dev/null 2>&1; then
    git remote add origin "https://github.com/$FULL.git"
fi

# --- 2. owner placeholder ----------------------------------------------------
if grep -rl "__GH_OWNER__" --exclude-dir=.git --exclude="setup-remote.sh" . >/dev/null 2>&1; then
    echo "==> Replacing __GH_OWNER__ with $OWNER"
    grep -rl "__GH_OWNER__" --exclude-dir=.git --exclude="setup-remote.sh" . \
        | while read -r f; do
            sed -i "s/__GH_OWNER__/$OWNER/g" "$f"
        done
    git add -A
    git commit -s -m "chore: set repository owner in project files"
fi

echo "==> Pushing main"
git push -u origin main

# --- 3. develop --------------------------------------------------------------
if ! git show-ref --verify --quiet refs/heads/develop; then
    git branch develop main
fi
git push -u origin develop
gh api -X PATCH "repos/$FULL" -f default_branch=main >/dev/null

# --- 4. labels ---------------------------------------------------------------
echo "==> Creating labels"
create_label() { # name color description
    gh label create "$1" --repo "$FULL" --color "$2" --description "$3" --force
}
create_label "type/feature"      "0e8a16" "New functionality"
create_label "type/bug"          "d73a4a" "Defect"
create_label "type/docs"         "0075ca" "Documentation"
create_label "type/ci"           "6f42c1" "CI/CD and repository automation"
create_label "priority/critical" "b60205" "Fix immediately (SLA: 7 days for security)"
create_label "priority/high"     "d93f0b" "Fix in the current iteration"
create_label "priority/medium"   "fbca04" "Plan within the quarter"
create_label "priority/low"      "c2e0c6" "Best effort"
create_label "security"          "ee0701" "Security-relevant (triage per docs/VULN-HANDLING.md)"

# --- 5. repository variables --------------------------------------------------
echo "==> Setting repository variables"
gh variable set YOCTO_RUNNER_LABEL --repo "$FULL" --body "yocto-builder"
gh variable set YOCTO_IMAGE        --repo "$FULL" --body "demofirmware-image"
gh variable set SIGNING_METHOD     --repo "$FULL" --body "cosign"

# --- 6. security features -----------------------------------------------------
echo "==> Enabling Dependabot alerts and security updates"
gh api -X PUT "repos/$FULL/vulnerability-alerts" >/dev/null
gh api -X PUT "repos/$FULL/automated-security-fixes" >/dev/null

echo "==> Enabling Private Vulnerability Reporting"
gh api -X PUT "repos/$FULL/private-vulnerability-reporting" >/dev/null \
    || echo "WARN: could not enable PVR via API - enable it manually (docs/SETUP-MANUALE.md §4)"

echo "==> Enabling secret scanning + push protection"
gh api -X PATCH "repos/$FULL" --input - >/dev/null <<'JSON' \
    || echo "WARN: secret scanning not enabled via API - check plan/visibility (docs/SETUP-MANUALE.md §4)"
{
  "security_and_analysis": {
    "secret_scanning": {"status": "enabled"},
    "secret_scanning_push_protection": {"status": "enabled"}
  }
}
JSON

# --- 7. rulesets ---------------------------------------------------------------
# Idempotency: delete existing rulesets with the same names, then recreate.
echo "==> Creating rulesets"
existing=$(gh api "repos/$FULL/rulesets" --jq '.[] | [.id, .name] | @tsv' 2>/dev/null || true)
for name in protect-main protect-develop protect-release branch-naming; do
    id=$(printf '%s\n' "$existing" | awk -F'\t' -v n="$name" '$2 == n {print $1}')
    if [ -n "$id" ]; then
        gh api -X DELETE "repos/$FULL/rulesets/$id" >/dev/null
    fi
done

gh api -X POST "repos/$FULL/rulesets" --input - >/dev/null <<'JSON'
{
  "name": "protect-main",
  "target": "branch",
  "enforcement": "active",
  "conditions": {"ref_name": {"include": ["refs/heads/main"], "exclude": []}},
  "rules": [
    {"type": "deletion"},
    {"type": "non_fast_forward"},
    {"type": "required_linear_history"},
    {"type": "required_signatures"},
    {"type": "pull_request", "parameters": {
      "required_approving_review_count": 1,
      "dismiss_stale_reviews_on_push": true,
      "require_code_owner_review": false,
      "require_last_push_approval": false,
      "required_review_thread_resolution": true
    }},
    {"type": "required_status_checks", "parameters": {
      "strict_required_status_checks_policy": true,
      "required_status_checks": [
        {"context": "lint"},
        {"context": "build"},
        {"context": "branch-name"}
      ]
    }}
  ]
}
JSON
echo "    protect-main"

gh api -X POST "repos/$FULL/rulesets" --input - >/dev/null <<'JSON'
{
  "name": "protect-develop",
  "target": "branch",
  "enforcement": "active",
  "conditions": {"ref_name": {"include": ["refs/heads/develop"], "exclude": []}},
  "rules": [
    {"type": "deletion"},
    {"type": "non_fast_forward"},
    {"type": "required_signatures"},
    {"type": "pull_request", "parameters": {
      "required_approving_review_count": 1,
      "dismiss_stale_reviews_on_push": true,
      "require_code_owner_review": false,
      "require_last_push_approval": false,
      "required_review_thread_resolution": true
    }},
    {"type": "required_status_checks", "parameters": {
      "strict_required_status_checks_policy": true,
      "required_status_checks": [
        {"context": "lint"},
        {"context": "branch-name"}
      ]
    }}
  ]
}
JSON
echo "    protect-develop"

gh api -X POST "repos/$FULL/rulesets" --input - >/dev/null <<'JSON'
{
  "name": "protect-release",
  "target": "branch",
  "enforcement": "active",
  "conditions": {"ref_name": {"include": ["refs/heads/release/*"], "exclude": []}},
  "rules": [
    {"type": "deletion"},
    {"type": "non_fast_forward"},
    {"type": "required_signatures"},
    {"type": "pull_request", "parameters": {
      "required_approving_review_count": 1,
      "dismiss_stale_reviews_on_push": true,
      "require_code_owner_review": false,
      "require_last_push_approval": false,
      "required_review_thread_resolution": true
    }},
    {"type": "required_status_checks", "parameters": {
      "strict_required_status_checks_policy": true,
      "required_status_checks": [
        {"context": "lint"},
        {"context": "build"},
        {"context": "branch-name"}
      ]
    }}
  ]
}
JSON
echo "    protect-release"

# Branch naming: block creation of any branch that does not match the
# documented conventions. Repo admins can bypass (e.g. maintenance),
# and the branch-name-check workflow still gates their PRs.
gh api -X POST "repos/$FULL/rulesets" --input - >/dev/null <<'JSON'
{
  "name": "branch-naming",
  "target": "branch",
  "enforcement": "active",
  "bypass_actors": [
    {"actor_id": 5, "actor_type": "RepositoryRole", "bypass_mode": "always"}
  ],
  "conditions": {"ref_name": {
    "include": ["~ALL"],
    "exclude": [
      "refs/heads/main",
      "refs/heads/develop",
      "refs/heads/feature/*",
      "refs/heads/release/*",
      "refs/heads/hotfix/*",
      "refs/heads/dependabot/**/*"
    ]
  }},
  "rules": [
    {"type": "creation"}
  ]
}
JSON
echo "    branch-naming"

# --- 8. repository settings -----------------------------------------------------
echo "==> Repository hygiene settings"
gh api -X PATCH "repos/$FULL" \
    -F allow_squash_merge=true \
    -F allow_merge_commit=true \
    -F allow_rebase_merge=false \
    -F squash_merge_commit_title=PR_TITLE \
    -F squash_merge_commit_message=PR_BODY \
    -F delete_branch_on_merge=true \
    -F has_wiki=false \
    -F has_projects=false >/dev/null

echo
echo "==> Done. Verify with:"
echo "    gh api repos/$FULL/rulesets --jq '.[] | {name, enforcement}'"
echo
echo "Remaining manual steps: docs/SETUP-MANUALE.md"
