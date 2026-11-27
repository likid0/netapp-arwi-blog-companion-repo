#!/usr/bin/env bash
# assume-and-use.sh — the end-to-end exchange: present a JWT, get temporary S3
# credentials, use them. No long-lived S3 access key anywhere.
#   JWT=$(./get-token.sh | tail -1)  ./assume-and-use.sh "$JWT"
set -euo pipefail

S3_STS_ENDPOINT=${S3_STS_ENDPOINT:-https://<s3-endpoint>:10443}
ROLE_ARN=${ROLE_ARN:-arn:aws:iam::<account-id>:role/sts-web-role}
SESSION=${SESSION:-blog-demo}
JWT=${1:?usage: assume-and-use.sh <jwt>}
export AWS_DEFAULT_REGION=${AWS_DEFAULT_REGION:-us-east-1}
# Point at the grid CA so TLS verifies; for a throwaway lab use --no-verify-ssl.
export AWS_CA_BUNDLE=${AWS_CA_BUNDLE:-/path/to/grid-ca.pem}

aws sts assume-role-with-web-identity \
  --endpoint-url "$S3_STS_ENDPOINT" \
  --role-arn "$ROLE_ARN" --role-session-name "$SESSION" \
  --web-identity-token "$JWT" --duration-seconds 3600 > creds.json
cat creds.json

export AWS_ACCESS_KEY_ID=$(jq -r .Credentials.AccessKeyId     creds.json)
export AWS_SECRET_ACCESS_KEY=$(jq -r .Credentials.SecretAccessKey creds.json)
export AWS_SESSION_TOKEN=$(jq -r .Credentials.SessionToken    creds.json)

aws --endpoint-url "$S3_STS_ENDPOINT" s3 ls
