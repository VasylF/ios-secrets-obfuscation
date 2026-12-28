#!/bin/bash
# Fails if a secret from the template appears in plain text anywhere in an app bundle.
# Usage: check-binary.sh <path to .app>, with secrets in environment variables.
set -euo pipefail

readonly app="$1"
template="$(dirname "$0")/../../confidential.template.yml"
[[ -d "$app" ]] || { echo "error: $app not found." >&2; exit 1; }

while read -r name; do
  value="${!name:?is not set}"
  # -f keeps the value out of the process list.
  if LC_ALL=C grep -raqF -f <(printf '%s\n' "$value") "$app"; then
    echo "error: Secret '$name' is in plain text in $app." >&2
    exit 1
  fi
  echo "'$name' not found in plain text."
done < <(sed -n 's/^ *- name: *//p' "$template")
