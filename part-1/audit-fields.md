# StorageGRID audit fields for federated STS access

The grid's `audit.log` (on the Admin Node, `/var/local/audit/export/audit.log`) stamps every federated
request with the identity behind it. These are the fields that matter for AssumeRoleWithWebIdentity and
the S3 operations that follow. Full field reference: StorageGRID *Audit message reference* in the docs.

## The AssumeRoleWithWebIdentity event — audit type `ARWI`

| Field | Meaning |
|-------|---------|
| `ATYP` | `ARWI` — the AssumeRoleWithWebIdentity call |
| `RSLT` | result (`SUCS` = success) |
| `STRO` | the role (group ARN) that was assumed |
| `STSN` | role session name |
| `STDU` | requested duration (seconds) |
| `STIS` | token **issuer** (the JWT `iss` claim) |
| `STSB` | token **subject** (the JWT `sub` claim) |
| `STAU` | token **audience** (the JWT `aud` claim) |
| `STPI` | ID of the tenant's OIDC provider that matched the issuer |
| `SAIP` / `TLIP` | client IP / endpoint (local) IP |
| `HTRH` | request headers, including the User-Agent |

## A federated S3 operation — audit types `SPUT`, `SGET`, `SDEL`, `SHEA`, `SLST`

| Field | Meaning |
|-------|---------|
| `ATYP` | S3 operation (`SPUT` = PUT, `SGET` = GET/list, `SDEL` = DELETE, …) |
| `ASRU` | assumed role (group URN) |
| `ASRS` | assumed-role **session** URN (`…assumed-role/<role>/<session>`) |
| `STIS` / `STSB` / `STAU` / `STPI` | issuer / subject / audience / provider ID, carried from the token onto the data op |
| `S3AK` | the **temporary** access key used (from the assume-role response) |
| `SACC` / `S3AI` | account name / account ID |
| `S3BK` / `S3KY` | bucket / object key |

The takeaway: a data operation is never anonymous. It resolves to an issuer + subject + assumed role +
session, down to the individual object — so a suspicious request traces back to one real identity, and
revocation has a single address (disable the subject or client in the IdP).
