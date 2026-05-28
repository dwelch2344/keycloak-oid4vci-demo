#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'

WORK_DIR="$PWD"
SENSITIVE_DIR="$WORK_DIR/.sensitive"

SSL_SERVER_CERT="$SENSITIVE_DIR/keycloak-server.crt.pem"
SSL_SERVER_KEY="$SENSITIVE_DIR/keycloak-server.key.pem"
SSL_TRUST_STORE="$SENSITIVE_DIR/kc_keystore.pkcs12"

# ---------------------------------------------------------------------------
# Generate self-signed server certificate if missing
# ---------------------------------------------------------------------------
if [[ ! -f "$SSL_SERVER_KEY" || ! -f "$SSL_SERVER_CERT" ]]; then
    echo "Generating self-signed server certificate..."
    openssl req -newkey rsa:2048 -nodes \
        -keyout "$SSL_SERVER_KEY" -x509 -days 3650 \
        -out "$SSL_SERVER_CERT" -config "$WORK_DIR/config/setup/cert-config.txt" \
        -extensions v3_req
else
    echo "Server key/certificate already exist. Skipping generation."
fi

# # ---------------------------------------------------------------------------
# # Import server certificate into truststore if missing
# # ---------------------------------------------------------------------------
# if [[ ! -f "$SSL_TRUST_STORE" ]]; then
#     echo "Importing server certificate into trust store..."
#     keytool -importcert -trustcacerts -noprompt \
#         -alias localhost \
#         -file "$SSL_SERVER_CERT" \
#         -keystore "$SSL_TRUST_STORE" \
#         -storepass "$SSL_TRUST_STORE_PASS"
# else
#     echo "Trust store already exists. Skipping import."
# fi
