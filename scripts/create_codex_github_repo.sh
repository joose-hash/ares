#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <repo-name> [private|public]"
  exit 1
fi

REPO_NAME="$1"
VISIBILITY="${2:-private}"

if [[ -z "${GITHUB_TOKEN:-}" ]]; then
  echo "GITHUB_TOKEN is required"
  exit 1
fi

if [[ -z "${GITHUB_OWNER:-}" ]]; then
  echo "GITHUB_OWNER is required (user or org login)"
  exit 1
fi

if [[ "$VISIBILITY" != "private" && "$VISIBILITY" != "public" ]]; then
  echo "Visibility must be private or public"
  exit 1
fi

API_BASE="https://api.github.com"
AUTH_HEADER="Authorization: Bearer ${GITHUB_TOKEN}"
ACCEPT_HEADER="Accept: application/vnd.github+json"

AUTH_USER=$(curl -fsSL -H "$AUTH_HEADER" -H "$ACCEPT_HEADER" "${API_BASE}/user" | python3 -c 'import json,sys; print(json.load(sys.stdin)["login"])')

if [[ "$GITHUB_OWNER" == "$AUTH_USER" ]]; then
  CREATE_URL="${API_BASE}/user/repos"
else
  CREATE_URL="${API_BASE}/orgs/${GITHUB_OWNER}/repos"
fi

PAYLOAD=$(python3 - <<PY
import json
print(json.dumps({
  "name": "${REPO_NAME}",
  "private": ${VISIBILITY} == "private",
  "has_issues": True,
  "has_projects": False,
  "has_wiki": False,
  "auto_init": True,
  "description": "Isolated Codex workspace repository"
}))
PY
)

RESPONSE=$(curl -fsSL -X POST -H "$AUTH_HEADER" -H "$ACCEPT_HEADER" "$CREATE_URL" -d "$PAYLOAD")
CLONE_URL=$(printf '%s' "$RESPONSE" | python3 -c 'import json,sys; print(json.load(sys.stdin)["clone_url"])')
HTML_URL=$(printf '%s' "$RESPONSE" | python3 -c 'import json,sys; print(json.load(sys.stdin)["html_url"])')

TARGET_DIR="${PWD}/${REPO_NAME}"
if [[ -e "$TARGET_DIR" ]]; then
  echo "Target directory already exists: $TARGET_DIR"
  exit 1
fi

git clone "$CLONE_URL" "$TARGET_DIR"

mkdir -p "$TARGET_DIR/.devcontainer" "$TARGET_DIR/.github/workflows"

cat > "$TARGET_DIR/.devcontainer/devcontainer.json" <<JSON
{
  "name": "Codex Workspace",
  "image": "mcr.microsoft.com/devcontainers/base:ubuntu-24.04",
  "postCreateCommand": "sudo apt-get update && sudo apt-get install -y git curl ripgrep",
  "customizations": {
    "vscode": {
      "extensions": [
        "ms-azuretools.vscode-docker",
        "eamodio.gitlens"
      ]
    }
  }
}
JSON

cat > "$TARGET_DIR/.github/workflows/ci.yml" <<YAML
name: CI

on:
  pull_request:
  push:
    branches: [ main ]

jobs:
  lint:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Basic checks
        run: |
          test -f README.md
          echo "Repository bootstrapped for Codex"
YAML

cat > "$TARGET_DIR/README.md" <<MD
# ${REPO_NAME}

Isolated repository for Codex tasks.

## Security baseline

- Keep repository private by default.
- Use a dedicated fine-grained token scoped only to this repository.
- Add required repository secrets in Settings -> Secrets and variables -> Actions.

## Development environment

- Open in GitHub Codespaces, or
- Use Dev Container with \.devcontainer/devcontainer.json.
MD

(
  cd "$TARGET_DIR"
  git add .
  git commit -m "chore: bootstrap isolated Codex workspace"
)

echo "Created repository: $HTML_URL"
echo "Local clone: $TARGET_DIR"
echo "Next step: cd $TARGET_DIR && git push"
