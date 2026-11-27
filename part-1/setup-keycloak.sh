#!/usr/bin/env bash
# setup-keycloak.sh — stand up a Keycloak realm as an OIDC provider for
# StorageGRID STS AssumeRoleWithWebIdentity (Part 1 of the ARWI blog series).
#
# Creates: realm, a confidential client, a test user in a group, and the two
# protocol mappers StorageGRID needs — an AUDIENCE mapper (so the token's `aud`
# names the client) and a GROUPS mapper. Run the kcadm.sh commands inside your
# Keycloak container, e.g.  podman exec keycloak /opt/keycloak/bin/kcadm.sh ...
#
# StorageGRID requires the issuer and JWKS URL to be https:// — serve Keycloak
# over TLS, not plain-HTTP dev mode.
set -euo pipefail

REALM=sgws
CLIENT_ID=sg-sts-client
CLIENT_SECRET=${CLIENT_SECRET:-$(openssl rand -hex 20)}
TEST_USER=sgwebuser
TEST_PASSWORD=${TEST_PASSWORD:-$(openssl rand -base64 18)}
TEST_GROUP=sg-tenant-users

kc() { kcadm.sh "$@"; }   # assumes kcadm.sh is on PATH and already logged in

# --- realm, client, user -----------------------------------------------------
kc create realms -s realm="$REALM" -s enabled=true -s accessTokenLifespan=300
kc create clients -r "$REALM" \
  -s clientId="$CLIENT_ID" -s enabled=true -s publicClient=false \
  -s secret="$CLIENT_SECRET" -s directAccessGrantsEnabled=true -s 'redirectUris=["https://localhost/*"]'
kc create groups -r "$REALM" -s name="$TEST_GROUP"
kc create users  -r "$REALM" -s username="$TEST_USER" -s enabled=true \
  -s emailVerified=true -s email="${TEST_USER}@${REALM}.lab" -s firstName=SG -s lastName=WebUser
kc set-password  -r "$REALM" --username "$TEST_USER" --new-password "$TEST_PASSWORD"
USER_ID=$(kc get users -r "$REALM" -q username="$TEST_USER" --fields id \
  | python3 -c "import sys,json;print(json.load(sys.stdin)[0]['id'])")
GROUP_ID=$(kc get groups -r "$REALM" -q name="$TEST_GROUP" --fields id \
  | python3 -c "import sys,json;print(json.load(sys.stdin)[0]['id'])")
kc update "users/${USER_ID}/groups/${GROUP_ID}" -r "$REALM" -s realm="$REALM" -s userId="$USER_ID" -s groupId="$GROUP_ID" -n

CUUID=$(kc get clients -r "$REALM" -q clientId="$CLIENT_ID" --fields id \
  | python3 -c "import sys,json;print(json.load(sys.stdin)[0]['id'])")

# --- audience mapper: stamp the client into the token's aud claim ------------
kc create "clients/${CUUID}/protocol-mappers/models" -r "$REALM" \
  -s name=sg-sts-audience -s protocol=openid-connect \
  -s protocolMapper=oidc-audience-mapper \
  -s 'config."included.client.audience"='"$CLIENT_ID" \
  -s 'config."access.token.claim"=true'

# --- groups mapper: realm group names into a "groups" claim ------------------
kc create "clients/${CUUID}/protocol-mappers/models" -r "$REALM" \
  -s name=sg-groups -s protocol=openid-connect \
  -s protocolMapper=oidc-group-membership-mapper \
  -s 'config."claim.name"=groups' -s 'config."full.path"=false' \
  -s 'config."access.token.claim"=true'

echo "Client secret: $CLIENT_SECRET"
echo "Test user password: $TEST_PASSWORD"
echo "Issuer:   https://<keycloak-host>:8443/realms/${REALM}"
echo "JWKS URL: https://<keycloak-host>:8443/realms/${REALM}/protocol/openid-connect/certs"
