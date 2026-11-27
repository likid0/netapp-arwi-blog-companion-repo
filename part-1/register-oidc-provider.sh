#!/usr/bin/env bash
# register-oidc-provider.sh — tell a StorageGRID tenant to trust a Keycloak realm.
# Registers the OIDC provider via the Tenant Management API (one provider per tenant).
# The issuer and jwksUrl must be https://. The provider needs the CA that signed the
# IdP's certificate (CA_CERT_FILE -> caCertPEM) unless INSECURE_TLS=true, which skips
# certificate verification on the JWKS fetch and belongs in a lab.
set -euo pipefail

ADMIN_NODE=${ADMIN_NODE:-https://<admin-node>}
ACCOUNT_ID=${ACCOUNT_ID:-<20-digit-account-id>}
TENANT_PASSWORD=${TENANT_PASSWORD:?set TENANT_PASSWORD}
ISSUER=${ISSUER:-https://<keycloak-host>:8443/realms/sgws}
CLIENT_ID=${CLIENT_ID:-sg-sts-client}
INSECURE_TLS=${INSECURE_TLS:-false}   # true only for labs without a CA file
CA_CERT_FILE=${CA_CERT_FILE:-}        # PEM file of the CA that signed the IdP certificate

if [[ "$INSECURE_TLS" != "true" && -z "$CA_CERT_FILE" ]]; then
  echo "set CA_CERT_FILE (PEM of the IdP's CA) or INSECURE_TLS=true for a lab" >&2; exit 1
fi

TOKEN=$(curl -sk -X POST "${ADMIN_NODE}/api/v4/authorize" \
  -H "Content-Type: application/json" \
  -d "{\"username\":\"root\",\"password\":\"${TENANT_PASSWORD}\",\"accountId\":\"${ACCOUNT_ID}\"}" \
  | jq -r .data)

BODY=$(jq -n --arg issuer "$ISSUER" --arg cid "$CLIENT_ID" \
  --arg ca "${CA_CERT_FILE:+$(cat "$CA_CERT_FILE")}" --argjson insecure "$INSECURE_TLS" \
  '{name:"keycloak-sgws", issuer:$issuer, clientIds:[$cid],
    jwksUrl:($issuer+"/protocol/openid-connect/certs"), insecureTLS:$insecure}
   + (if $ca != "" then {caCertPEM:$ca} else {} end)')

curl -sk -X POST "${ADMIN_NODE}/api/v4/org/sts-oidc-providers" \
  -H "Authorization: Bearer ${TOKEN}" -H "Content-Type: application/json" \
  -d "$BODY" | jq '.data | {name, issuer, clientIds, jwksUrl, insecureTLS, arn, urn, lastError}'
