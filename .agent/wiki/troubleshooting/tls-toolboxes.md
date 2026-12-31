---
type: Troubleshooting
title: TLS in Toolboxes
description: Fixing TLS/SSL certificate issues in Fedora Toolbox containers
tags: [troubleshooting, toolbox, tls, ssl, certificates]
---

# TLS in Toolboxes

**Symptom:** Cargo, curl, or other tools hang or fail on HTTPS connections

## The Problem

Toolboxes may lack proper CA certificates for vendored OpenSSL (used by cargo, etc.).

## Solution

Add to your toolbox Containerfile:

```dockerfile
# Install CA certificates first (critical for TLS/HTTPS)
RUN dnf -y install ca-certificates \
    && update-ca-trust extract \
    && dnf clean all

# Set SSL certificate environment variables for vendored OpenSSL
ENV SSL_CERT_FILE=/etc/pki/ca-trust/extracted/pem/tls-ca-bundle.pem
ENV SSL_CERT_DIR=/etc/pki/tls/certs
```

## Why This Happens

- System OpenSSL 3.x works fine with system CA certificates
- Vendored OpenSSL (in cargo, Node, etc.) doesn't know where to find them
- Setting `SSL_CERT_FILE` and `SSL_CERT_DIR` tells vendored OpenSSL where to look

## Verify Fix

After rebuilding and recreating the toolbox:

```bash
toolbox enter dev

# Test HTTPS
curl -I https://github.com

# Test cargo
cargo search serde
```

## Related

- [Configure Zed IDE](../procedures/configure-zed.md)
- [toolboxes/Containerfile.opencode-base](../../toolboxes/Containerfile.opencode-base)
