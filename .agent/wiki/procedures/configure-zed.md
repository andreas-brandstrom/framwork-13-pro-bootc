---
type: Procedure
title: Configure Zed IDE
description: Setting up Zed to use opencode running in a toolbox
tags: [zed, ide, toolbox, opencode, procedure]
---

# Configure Zed IDE

## Build and Create Toolbox

```bash
# Build the image
podman build -t localhost/opencode-base:latest \
  -f toolboxes/Containerfile.opencode-base .

# Create toolbox
toolbox create --image localhost/opencode-base:latest opencode-base
```

## Configure Zed

Add to `~/.config/zed/settings.json`:

```json
{
  "agent_servers": {
    "OpenCode": {
      "command": "toolbox",
      "args": ["run", "--container", "opencode-base", "opencode", "acp"]
    }
  }
}
```

## Schema Variations

Zed's settings schema may vary by version:

- If `agent_servers` shows as deprecated, try `coding_agents`
- If neither works, check Zed documentation for your version
- Project-scoped `.zed/settings.json` may work when global doesn't

## Verify

1. Open Zed
2. Look for OpenCode agent in the agent panel
3. Start a conversation - it should run inside the toolbox

## How It Works

- `toolbox run` executes opencode inside the container
- The toolbox bind-mounts your `$HOME` and current working directory
- Path resolution matches between Zed and opencode (critical for ACP)

## TLS/SSL Issues in Toolbox

If cargo or other tools hang on HTTPS:

```dockerfile
# In your toolbox Containerfile:
RUN dnf -y install ca-certificates \
    && update-ca-trust extract \
    && dnf clean all

ENV SSL_CERT_FILE=/etc/pki/ca-trust/extracted/pem/tls-ca-bundle.pem
ENV SSL_CERT_DIR=/etc/pki/tls/certs
```

See [TLS in Toolboxes](../troubleshooting/tls-toolboxes.md) for details.

## Related

- [TLS in Toolboxes](../troubleshooting/tls-toolboxes.md)
- [toolboxes/README.md](../../toolboxes/README.md)
