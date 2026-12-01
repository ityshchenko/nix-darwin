#!/usr/bin/env bash
# Fails if the repo would publish anything other than sops-encrypted secrets.
# Checks only git-tracked files, so run it after `git add`/commit, or in CI.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"
fail=0
err() { echo "FAIL: $*" >&2; fail=1; }

# 1. Private key material must never be tracked.
while IFS= read -r f; do
  case "$f" in
    keys.txt|*/keys.txt|*.age-key) err "private key file tracked: $f" ;;
  esac
done < <(git ls-files)

# 2. Every secrets*.yaml must be a sops file with only ENC[...] values.
while IFS= read -r f; do
  case "$(basename "$f")" in
    secrets*.yaml) ;;
    *) continue ;;
  esac
  if ! grep -q '^sops:' "$f"; then
    err "$f has no sops: metadata block (not encrypted)"
    continue
  fi
  # Top-level "key: value" lines before the sops: block must hold encrypted values.
  awk '/^sops:/{exit} /^[A-Za-z0-9_.-]+:/{print}' "$f" |
    grep -v 'ENC\[AES256_GCM,' >/tmp/check-secrets.plain || true
  if [ -s /tmp/check-secrets.plain ]; then
    err "$f has plaintext values:"
    sed 's/^/    /' /tmp/check-secrets.plain | cut -c1-80 >&2
  fi
  rm -f /tmp/check-secrets.plain
done < <(git ls-files)

# 3. Scan tracked content for key and token patterns.
# This script excludes itself because it contains the patterns.
patterns='AGE-SECRET-KEY-1|AGE-PLUGIN-[A-Z0-9]+-1|-----BEGIN [A-Z ]*PRIVATE KEY-----|gh[pousr]_[A-Za-z0-9]{36,}|github_pat_[A-Za-z0-9_]{20,}|tskey-[a-z]+-[A-Za-z0-9]+'
if hits=$(git grep -nIE "$patterns" -- . ':!scripts/check-secrets.sh' 2>/dev/null); then
  err "secret-like strings found:"
  echo "$hits" | cut -c1-160 >&2
  fail=1
fi

if [ "$fail" -ne 0 ]; then
  echo "secret check failed" >&2
  exit 1
fi
echo "secret check passed: only sops-encrypted secrets are tracked"
