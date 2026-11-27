#!/usr/bin/env bash
# get-token.sh — fetch a web identity token (JWT) from Keycloak and print its
# decoded header and claims. Prints the raw JWT on the last line so you can
# capture it:  JWT=$(./get-token.sh | tail -1)
set -euo pipefail

ISSUER=${ISSUER:-https://<keycloak-host>:8443/realms/sgws}
CLIENT_ID=${CLIENT_ID:-sg-sts-client}
CLIENT_SECRET=${CLIENT_SECRET:?set CLIENT_SECRET}
USERNAME=${USERNAME:-sgwebuser}
PASSWORD=${PASSWORD:?set PASSWORD (the test user password printed by setup-keycloak.sh)}

JWT=$(curl -sk -X POST "${ISSUER}/protocol/openid-connect/token" \
  -d grant_type=password -d client_id="$CLIENT_ID" -d client_secret="$CLIENT_SECRET" \
  -d username="$USERNAME" -d password="$PASSWORD" -d scope=openid | jq -r .access_token)

decode() { echo "$1" | cut -d. -f"$2" | base64 -d 2>/dev/null | jq .; }
echo "# header" >&2 ; decode "$JWT" 1 >&2
echo "# claims" >&2 ; echo "$JWT" | cut -d. -f2 | base64 -d 2>/dev/null \
  | jq '{iss, sub, aud, azp, preferred_username, groups, exp}' >&2
echo "$JWT"
