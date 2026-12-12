#!/usr/bin/env bash
# Fails the build if a secret looks committed: a password-bearing file name,
# a high-signal token, or a literal password assigned to a variable.
set -uo pipefail

fail=0

# 1) files that should never be in the tree
bad_names=$(git ls-files \
  | grep -v -E '^(ci/secret-scan\.sh|\.gitignore)$' \
  | grep -E -i '(^|/)([^/]*password[^/]*|[^/]*secret[^/]*|[^/]*\.env|[^/]*\.env\.[^/]*|[^/]*\.pem|[^/]*\.p12|[^/]*\.pfx|[^/]*\.jks|[^/]*\.keystore|id_rsa[^/]*|id_ed25519[^/]*)$' || true)
if [ -n "$bad_names" ]; then
  echo "::error::secret-bearing files are tracked in this repo:"
  echo "$bad_names"
  fail=1
fi

# 2) high-signal credential patterns anywhere in tracked text files
hits=$(git grep -n -I -E 'ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{30,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|xox[baprs]-[0-9A-Za-z-]{10,}' -- . || true)
if [ -n "$hits" ]; then
  echo "::error::credential-looking token found:"
  echo "$hits"
  fail=1
fi

# 3) a literal value assigned to a password-ish variable (references are fine)
hits2=$(git grep -n -I -E '[A-Za-z_]*(PASS|PASSWD|PASSWORD|SECRET|TOKEN|API_KEY)[A-Za-z_]*[[:space:]]*=[[:space:]]*[^$"'"'"'[:space:]][A-Za-z0-9/+_.-]{11,}' -- . || true)
if [ -n "$hits2" ]; then
  echo "::error::a literal password/secret is assigned in the source:"
  echo "$hits2"
  fail=1
fi

if [ "$fail" -ne 0 ]; then
  echo "Secret scan failed. Keep secrets in the vault and in GitHub Actions secrets."
  exit 1
fi
echo "Secret scan clean."
