#!/usr/bin/env bash
# register-oidc-provider.sh — tell a StorageGRID tenant to trust a Keycloak realm.
# Registers the OIDC provider via the Tenant Management API (max one per tenant).
# StorageGRID enforces https:// on both issuer and jwksUrl; insecureTLS only skips
# certificate TRUST checking (self-signed labs), it does not relax the scheme.
set -euo pipefail

ADMIN_NODE=${ADMIN_NODE:-https://<admin-node>}
ACCOUNT_ID=${ACCOUNT_ID:-<20-digit-account-id>}
TENANT_PASSWORD=${TENANT_PASSWORD:?set TENANT_PASSWORD}
ISSUER=${ISSUER:-https://<keycloak-host>:8443/realms/sgws}
CLIENT_ID=${CLIENT_ID:-sg-sts-client}
INSECURE_TLS=${INSECURE_TLS:-false}   # true only for self-signed lab certs

TOKEN=$(curl -sk -X POST "${ADMIN_NODE}/api/v4/authorize" \
  -H "Content-Type: application/json" \
  -d "{\"username\":\"root\",\"password\":\"${TENANT_PASSWORD}\",\"accountId\":\"${ACCOUNT_ID}\"}" \
  | jq -r .data)

curl -sk -X POST "${ADMIN_NODE}/api/v4/org/sts-oidc-providers" \
  -H "Authorization: Bearer ${TOKEN}" -H "Content-Type: application/json" \
  -d "{
    \"name\": \"keycloak-sgws\",
    \"issuer\": \"${ISSUER}\",
    \"clientIds\": [\"${CLIENT_ID}\"],
    \"jwksUrl\": \"${ISSUER}/protocol/openid-connect/certs\",
    \"insecureTLS\": ${INSECURE_TLS}
  }" | jq '.data | {name, issuer, clientIds, jwksUrl, insecureTLS, arn}'
