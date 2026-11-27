# netapp-arwi-blog-companion-repo

Scripts and policy files for the NetApp StorageGRID blog series on federated S3 access with OIDC and
`AssumeRoleWithWebIdentity` (ARWI). Each part of the series has its own folder.

- [`part-1/`](part-1/README.md): Keycloak as the OIDC provider, role and trust policies, token exchange,
  audit-log fields.

Requires StorageGRID 12.2. Everything here targets a lab. Replace the example hostnames, account IDs and
secrets before you run anything against a real grid.
