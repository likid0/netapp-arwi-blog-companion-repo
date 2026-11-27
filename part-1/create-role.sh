#!/usr/bin/env bash
# create-role.sh — create a StorageGRID STS role (a group with s3 + s3Trust
# policies) from a JSON file. Use sts-web-role.json or sts-web-scoped.json.
#   ./create-role.sh sts-web-role.json
set -euo pipefail

ADMIN_NODE=${ADMIN_NODE:-https://<admin-node>}
ACCOUNT_ID=${ACCOUNT_ID:-<20-digit-account-id>}
TENANT_PASSWORD=${TENANT_PASSWORD:?set TENANT_PASSWORD}
ROLE_FILE=${1:?usage: create-role.sh <role.json>}

TOKEN=$(curl -sk -X POST "${ADMIN_NODE}/api/v4/authorize" \
  -H "Content-Type: application/json" \
  -d "{\"username\":\"root\",\"password\":\"${TENANT_PASSWORD}\",\"accountId\":\"${ACCOUNT_ID}\"}" \
  | jq -r .data)

# Strip the _comment field before POSTing (jq del), then create the group.
jq 'del(._comment)' "$ROLE_FILE" \
  | curl -sk -X POST "${ADMIN_NODE}/api/v4/org/groups" \
      -H "Authorization: Bearer ${TOKEN}" -H "Content-Type: application/json" \
      -d @- \
  | jq '{code, status, id: .data.id, uniqueName: .data.uniqueName}'
