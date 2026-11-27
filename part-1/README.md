# Part 1 — Federated S3 Access on StorageGRID with OIDC and AssumeRoleWithWebIdentity

Companion files for Part 1 of the ARWI blog series. Everything here was run against a StorageGRID 12.2
grid with Keycloak as the OIDC provider. The role policies and the trust-condition allow/deny behavior
are verified on that grid.

## Files

| File | What it is |
|------|-----------|
| `setup-keycloak.sh` | Create the realm, confidential client, test user, and the audience + groups protocol mappers |
| `register-oidc-provider.sh` | Register the Keycloak realm as a trusted OIDC provider on a StorageGRID tenant |
| `sts-web-role.json` | The demo role (group with `s3: s3:*` + a trust policy) — POST body for `/org/groups` |
| `sts-web-scoped.json` | Least-privilege, least-assumable role: one-bucket `s3` policy + a trust `Condition` pinning `aud` and `sub` |
| `create-role.sh` | Create a role from either JSON file |
| `get-token.sh` | Fetch a web identity token (JWT) from Keycloak and decode its claims |
| `assume-and-use.sh` | The exchange: present the JWT, get temporary credentials, use them against S3 |
| `audit-fields.md` | Reference for the `ARWI` / `SPUT` audit-log fields that carry the federated identity |

## What to replace for your environment

The JSON and scripts use the lab's concrete values so they match the blog. Swap in your own:

- **Account ID** — the 20-digit tenant account ID (example: `12345678901234567890`).
- **Issuer / Keycloak host** — `https://<keycloak-host>:8443/realms/sgws` and the matching
  `oidc-provider` URN in the trust policies.
- **Admin Node / S3 endpoint** — `<admin-node>` (Tenant Management API) and `<s3-endpoint>:10443`
  (serves both S3 and STS).
- **Bucket** — `sts-web-scoped.json` scopes to `ec21-test`; change it to your bucket.
- **Subject** — the `…:sub` condition in `sts-web-scoped.json` is one user's OIDC subject; get yours
  from `get-token.sh`.

## Order of operations

```bash
# 1. Stand up Keycloak (run the kcadm.sh commands inside your Keycloak container)
#    -> note the client secret, issuer URL and JWKS URL it prints
bash setup-keycloak.sh

# 2. Trust that issuer on the tenant
ADMIN_NODE=https://admin.example  ACCOUNT_ID=6214...  TENANT_PASSWORD=...  \
ISSUER=https://kc.example:8443/realms/sgws  CA_CERT_FILE=./keycloak-ca.pem \
  bash register-oidc-provider.sh

# 3. Create the role(s)
ADMIN_NODE=... ACCOUNT_ID=... TENANT_PASSWORD=...  bash create-role.sh sts-web-role.json
ADMIN_NODE=... ACCOUNT_ID=... TENANT_PASSWORD=...  bash create-role.sh sts-web-scoped.json

# 4. Get a token, then exchange it for temporary S3 credentials and use them
CLIENT_SECRET=...  PASSWORD=...  JWT=$(bash get-token.sh | tail -1)
ROLE_ARN=arn:aws:iam::6214...:role/sts-web-role  S3_STS_ENDPOINT=https://s3.example:10443 \
AWS_CA_BUNDLE=./grid-ca.pem  bash assume-and-use.sh "$JWT"
```

## Verifying the trust Condition (allow vs deny)

`sts-web-scoped.json` pins the token `sub`. A token for that subject is allowed; a valid token from the
same realm with a different subject is rejected with `AccessDenied`. A token whose `aud` matches no
registered client ID (missing audience mapper) fails earlier, with `InvalidIdentityToken`. The blog's
"Tightening the Trust Policy" section demonstrates the first case.

## TLS note

StorageGRID requires `https://` on the issuer and JWKS URL. Register the CA that signed Keycloak's
certificate with `CA_CERT_FILE` (sent as `caCertPEM`). `INSECURE_TLS=true` skips certificate
verification on the JWKS fetch and belongs in a lab; it never relaxes the `https://` requirement. For the
S3/STS client, point `AWS_CA_BUNDLE` (CLI) or `verify=` (boto3) at the grid's CA; `--no-verify-ssl` is for
throwaway labs only.

## Notes

- A tenant can register one OIDC provider. Keycloak and a Kubernetes issuer need separate tenants.
- The lab values in the JSON files (account ID, host, `sub`, bucket) are examples. Replace them before use.
- `setup-keycloak.sh` generates the client secret and test-user password and prints both.
