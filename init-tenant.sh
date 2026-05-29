#!/usr/bin/env bash
# amazon-pl-cmo tenant installer.
#
# Usage (via bootstrap repo):
#   curl -fsSL https://raw.githubusercontent.com/Darshanharia196/amazon-pl-cmo-bootstrap/main/init-tenant.sh \
#     | bash -s -- <tenant-name>
#
# Prereq: `gh auth login` and accepted invite to amazon-pl-cmo-owner.

set -euo pipefail

TENANT="${1:-}"
OWNER_REPO="Darshanharia196/amazon-pl-cmo-owner"

if [ -z "$TENANT" ]; then
  echo "usage: ... | bash -s -- <tenant-name>" >&2
  exit 1
fi

if ! echo "$TENANT" | grep -qE '^[a-z0-9-]+$'; then
  echo "✗ Tenant name must be lowercase letters, digits, hyphens only (got: '$TENANT')" >&2
  exit 1
fi

FRAMEWORK_DIR="$HOME/Documents/$TENANT-amazon"
DATA_DIR="$HOME/cmo-tenants/$TENANT-amazon"
ZSHENV="$HOME/.zshenv"

# 1. gh authenticated?
if ! gh auth status >/dev/null 2>&1; then
  echo "✗ Not logged in to GitHub." >&2
  echo "  Run: gh auth login" >&2
  exit 1
fi
GH_USER=$(gh api user --jq .login 2>/dev/null || echo "?")
echo "✓ GitHub auth: $GH_USER"

# 2. Access to owner repo?
if ! gh repo view "$OWNER_REPO" >/dev/null 2>&1; then
  echo "✗ No access to $OWNER_REPO." >&2
  echo "  If you have a pending invite, accept it at" >&2
  echo "    https://github.com/$OWNER_REPO/invitations" >&2
  echo "  then retry." >&2
  echo "  Otherwise, contact darshan.haria@allhome.in." >&2
  exit 1
fi
echo "✓ Access check: $OWNER_REPO reachable"

# 3. Don't clobber existing install
if [ -e "$FRAMEWORK_DIR" ]; then
  echo "✗ $FRAMEWORK_DIR already exists. Move or delete it first." >&2
  exit 1
fi
if [ -e "$DATA_DIR" ]; then
  echo "✗ $DATA_DIR already exists. Move or delete it first." >&2
  exit 1
fi

# 4. Clone framework
echo "→ Cloning framework to $FRAMEWORK_DIR …"
mkdir -p "$(dirname "$FRAMEWORK_DIR")"
gh repo clone "$OWNER_REPO" "$FRAMEWORK_DIR" >/dev/null 2>&1
VERSION=$(cat "$FRAMEWORK_DIR/cmo/release-version" 2>/dev/null || echo "?")
echo "✓ Framework at $VERSION"

# 5. Create data dir
echo "→ Creating data dir at $DATA_DIR …"
mkdir -p "$DATA_DIR/memory" "$DATA_DIR/shared/logs" "$DATA_DIR/shared/cache"
echo "✓ Data dir ready"

# 6. Set $CMO_DATA_DIR in zshenv (idempotent)
LINE="export CMO_DATA_DIR=$DATA_DIR"
if ! grep -qxF "$LINE" "$ZSHENV" 2>/dev/null; then
  echo "$LINE" >> "$ZSHENV"
  echo "✓ Added \$CMO_DATA_DIR to ~/.zshenv"
else
  echo "✓ \$CMO_DATA_DIR already in ~/.zshenv"
fi

cat <<EOF

✓ Setup complete.

Next steps:
  1. Open a NEW terminal (so env vars load)
  2. cd $FRAMEWORK_DIR
  3. claude
  4. Type /cmo

If you need to renew, contact darshan.haria@allhome.in.
EOF
