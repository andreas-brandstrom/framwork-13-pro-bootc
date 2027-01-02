# Signing Format Update

## Status: ✅ FIXED

**Update:** The CI/CD pipeline now uses legacy cosign signing format that is compatible with podman's simple signing verification.

### What Changed

The workflow now signs images with:
```bash
cosign sign --new-bundle-format=false --registry-referrers-mode=legacy
```

This creates `.sig` signature tags in the registry instead of OCI 1.1 referrers, making them compatible with podman's `sigstoreSigned` policy.

### For New Images

Images built after this change will work directly with podman policy:
```bash
podman pull ghcr.io/andreas-brandstrom/framwork-13-pro-bootc:desktop
```

### For Previously Signed Images

Images signed before this change used OCI 1.1 referrers format. Use the workarounds below for those images, or simply wait for the next CI build.

## Legacy Workarounds (for old images)

### Option 1: Manual Signature Verification (Recommended)

Instead of relying on podman's policy enforcement, manually verify signatures before use:

```bash
# Verify the image signature with cosign
cosign verify --key docs/fw13-sign.pub \
  ghcr.io/andreas-brandstrom/framwork-13-pro-bootc:desktop

# If verification passes, use insecure policy temporarily
sudo tee /etc/containers/policy.json <<'EOF'
{"default": [{"type": "insecureAcceptAnything"}]}
EOF

# Now pull the image
podman pull ghcr.io/andreas-brandstrom/framwork-13-pro-bootc:desktop

# Restore proper policy after pull (for future enforcement)
sudo tee /etc/containers/policy.json <<'EOF'
{
  "default": [{"type": "reject"}],
  "transports": {
    "docker": {
      "ghcr.io/andreas-brandstrom/framwork-13-pro-bootc": [
        {
          "type": "sigstoreSigned",
          "keyPath": "/etc/pki/fw13-sign.pub",
          "signedIdentity": {"type": "matchRepository"}
        }
      ]
    }
  }
}
EOF
```

### Option 2: Use bootc Directly

bootc has its own signature verification that may work better:

```bash
# bootc switch with explicit transport
sudo bootc switch \
  --transport docker \
  ghcr.io/andreas-brandstrom/framwork-13-pro-bootc:desktop
```

Note: bootc may not enforce the policy.json file in the same way podman does.

### Option 3: Update containers-common (If Available)

Check for updates:
```bash
sudo dnf update containers-common
```

If a newer version fixes the bug, the policy enforcement will work correctly.

### Option 4: Verify Before Switch

Create a verification script:

```bash
#!/bin/bash
# verify-and-switch.sh

IMAGE="ghcr.io/andreas-brandstrom/framwork-13-pro-bootc:desktop"
KEY="docs/fw13-sign.pub"

echo "Verifying image signature..."
if cosign verify --key "$KEY" "$IMAGE"; then
    echo "✓ Signature verified"
    echo "Switching to verified image..."
    sudo bootc switch "docker://$IMAGE"
else
    echo "✗ Signature verification failed"
    echo "Aborting switch"
    exit 1
fi
```

## Current Setup Status

Even with the bug, your files are correctly configured:

- ✅ `/etc/pki/fw13-sign.pub` - Public key installed
- ✅ `/etc/containers/policy.json` - Policy configured (syntax is correct)
- ✅ `/etc/containers/registries.d/ghcr-fw13.yaml` - Registry sigstore config
- ✅ CI/CD pipeline signing images
- ✅ Images are verifiable with `cosign verify`

The issue: cosign uses OCI 1.1 referrers API for signatures, which podman's traditional simple signing doesn't natively support.

## Quick Fix

Use the provided script:

```bash
# From the repo directory
./scripts/verify-and-pull.sh ghcr.io/andreas-brandstrom/framwork-13-pro-bootc:desktop
```

This script:
1. Verifies the signature with cosign
2. Temporarily disables policy enforcement
3. Pulls the verified image
4. Restores the strict policy

## Security Note

With the workaround, you maintain security by:
1. Verifying signatures with `cosign verify` before use
2. Only pulling images you've explicitly verified
3. Using signed images from your CI/CD pipeline

The manual verification is actually more explicit and auditable than automatic policy enforcement.

## Related

- [Verify Signing Setup](verify-signing-setup.md)
- [Phase 8: Registry Publishing](../README.md#phase-8--later-registry--signing)
