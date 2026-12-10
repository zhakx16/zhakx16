#!/usr/bin/env bash
# Apply the professional GitHub profile for zhakx16.
# Usage:
#   GITHUB_TOKEN=ghp_... ./apply-github-profile.sh
# The token is never hardcoded. It needs: profile, repo admin (description/topics),
# and contents write access for the special zhakx16/zhakx16 profile README repo.
set -euo pipefail

if [ -z "${GITHUB_TOKEN:-}" ]; then
  echo "ERROR: set GITHUB_TOKEN first (fine-grained or classic PAT with repo/profile access)." >&2
  exit 1
fi

DIR="$(cd "$(dirname "$0")" && pwd)"
API="https://api.github.com"

echo "==> Updating profile (name, bio, location, website)"
curl -fsSL -X PATCH "$API/user" \
  -H "Authorization: Bearer $GITHUB_TOKEN" \
  -H "Accept: application/vnd.github+json" \
  -d @"$DIR/profile-update.json"

echo "==> Updating repo descriptions & topics"
python3 - "$DIR/repo-updates.json" "$GITHUB_TOKEN" <<'PY'
import json, sys, urllib.request
updates = json.load(open(sys.argv[1]))
token = sys.argv[2]
for repo, payload in updates.items():
    for endpoint, body in [
        (f"https://api.github.com/repos/{repo}", {"description": payload["description"]}),
        (f"https://api.github.com/repos/{repo}/topics", {"names": payload["topics"]}),
    ]:
        method = "PUT" if endpoint.endswith("/topics") else "PATCH"
        req = urllib.request.Request(endpoint, method=method,
            data=json.dumps(body).encode(),
            headers={"Authorization": f"Bearer {token}",
                     "Accept": "application/vnd.github+json",
                     "Content-Type": "application/json"})
        with urllib.request.urlopen(req) as r:
            print(repo, endpoint.rsplit('/', 1)[-1], r.status)
PY

echo "==> Profile README is in $DIR — push it to the special repo:"
echo "    git init && git add README.md && git commit -m 'Professional profile README'"
echo "    git push https://github.com/zhakx16/zhakx16.git main"
echo "Done."
