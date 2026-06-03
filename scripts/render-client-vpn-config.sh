#!/usr/bin/env bash
set -euo pipefail

REGION="${1:-}"
ENDPOINT_ID="${2:-}"

if [[ -z "$REGION" || -z "$ENDPOINT_ID" ]]; then
  echo "Usage: $0 <aws-region> <client-vpn-endpoint-id>"
  echo "Example: $0 us-east-1 cvpn-endpoint-0123456789abcdef0"
  exit 1
fi

BASE_FILE="client-vpn-base.ovpn"
FULL_FILE="client-vpn-full.ovpn"
CLIENT_CERT_FILE=".client-vpn-client.crt"
CLIENT_KEY_FILE=".client-vpn-client.key"

if [[ ! -f "$CLIENT_CERT_FILE" || ! -f "$CLIENT_KEY_FILE" ]]; then
  echo "Missing $CLIENT_CERT_FILE or $CLIENT_KEY_FILE. Run terraform apply first with client_vpn_generate_certificates=true."
  echo "If you use external certificates, append your client cert/key manually to the exported .ovpn file."
  exit 1
fi

aws ec2 export-client-vpn-client-configuration \
  --region "$REGION" \
  --client-vpn-endpoint-id "$ENDPOINT_ID" \
  --query 'ClientConfiguration' \
  --output text > "$BASE_FILE"

cp "$BASE_FILE" "$FULL_FILE"
{
  echo ""
  echo "<cert>"
  cat "$CLIENT_CERT_FILE"
  echo "</cert>"
  echo "<key>"
  cat "$CLIENT_KEY_FILE"
  echo "</key>"
  echo "reneg-sec 0"
} >> "$FULL_FILE"

chmod 600 "$FULL_FILE"
echo "Created $FULL_FILE. Import this file into AWS VPN Client or OpenVPN client."
