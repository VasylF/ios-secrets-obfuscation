#!/bin/bash
# Renders confidential.yml from confidential.template.yml.
# The value of each secret comes from the environment variable with the same name.
set -euo pipefail
cd "$(dirname "$0")/../.."

readonly template="confidential.template.yml"
readonly output="confidential.yml"
readonly name_pattern='^ *- name: *([A-Za-z_][A-Za-z0-9_]*) *$'
readonly value_pattern='^( *value:)'
readonly quote="'"

umask 077
rendered="$(mktemp "$output.XXXXXX")"
trap 'rm -f "$rendered"' EXIT

name=""
failed=false
while IFS= read -r line || [[ -n "$line" ]]; do
  if [[ "$line" =~ $name_pattern ]]; then
    name="${BASH_REMATCH[1]}"
  elif [[ "$line" =~ $value_pattern ]]; then
    key="${BASH_REMATCH[1]}"
    value="${!name:-}"
    if [[ -z "$value" || "$value" == *$'\n'* ]]; then
      echo "error: Secret '$name' is missing, empty or multiline." >&2
      failed=true
    fi
    line="$key $quote${value//$quote/$quote$quote}$quote"
    name=""
  fi
  printf '%s\n' "$line"
done <"$template" >"$rendered"

if [[ "$failed" == true ]]; then
  rm -f "$output" # A stale file would hide the problem.
  exit 1
fi

mv "$rendered" "$output"
echo "$output is up to date."
