#!/bin/bash
# Scheme build pre-action for local builds: Keychain -> environment -> confidential.yml
# Xcode hides pre-action output, so it goes to get-secrets.log next to this script.
set -euo pipefail

# On CI, the workflow calls update-confidential-yml.sh itself.
[[ "${CI:-}" == "true" ]] && exit 0

cd "$(dirname "$0")"
exec >get-secrets.log 2>&1

readonly service="SecretsDemo"
readonly template="../../confidential.template.yml"

while read -r name; do
  if value="$(security find-generic-password -s "$service" -a "$name" -w)"; then
    export "$name=$value"
  else
    echo "Add it with: security add-generic-password -U -s $service -a $name -w"
  fi
done < <(sed -n 's/^ *- name: *//p' "$template")

./update-confidential-yml.sh
