#ifndef SECRETS_H
#define SECRETS_H

// Copy this file to secrets.h (which is gitignored) and fill in real values.
// Never commit secrets.h or any .pem/.crt/.key files to Git.

#define SECRET_AWS_IOT_ENDPOINT "YOUR_AWS_IOT_ENDPOINT.iot.REGION.amazonaws.com"

#define SECRET_CLAIM_CERT R"EOF(-----BEGIN CERTIFICATE-----
REPLACE_WITH_NEW_FLEET_PROVISIONING_CLAIM_CERTIFICATE
-----END CERTIFICATE-----)EOF"

#define SECRET_CLAIM_KEY R"EOF(-----BEGIN RSA PRIVATE KEY-----
REDACTED_PRIVATE_KEY
-----END RSA PRIVATE KEY-----)EOF"

#endif
