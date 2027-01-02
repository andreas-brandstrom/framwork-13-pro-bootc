# Verify Signed bootc Setup

This guide helps verify that your signed bootc container setup is working correctly.

## Prerequisites

Ensure you have:
- Public key installed: `/etc/pki/fw13-sign.pub`
- Container policy: `/etc/containers/policy.json`
- (Optional) Registry config: `/etc/containers/registries.d/ghcr-fw13.yaml`

## Quick Verification

### 1. Verify Signature with Cosign

```bash
# From the repo directory
cosign verify --key docs/fw13-sign.pub \
  ghcr.io/andreas-brandstrom/framwork-13-pro-bootc:desktop
```

**Expected output:**
- Multiple signature blocks (JSON)
- "The following checks were performed on each of these signatures"
- No errors

### 2. Test Policy Enforcement

#### Test A: Pull Signed Image (Should Succeed)

```bash
# Pull the signed image
sudo podman pull ghcr.io/andreas-brandstrom/framwork-13-pro-bootc:desktop
```

**Expected:** Image downloads successfully.

#### Test B: Pull Unsigned Image (Should Fail)

To test that unsigned images are rejected, temporarily modify the policy to reject all:

```bash
# Save current policy
sudo cp /etc/containers/policy.json /etc/containers/policy.json.bak

# Create reject-all policy for testing
sudo tee /etc/containers/policy.json <<'EOF'
{
  "default": [{"type": "reject"}]
}
EOF

# Try to pull an unsigned image (e.g., alpine)
sudo podman pull alpine:latest

# Should fail with signature verification error

# Restore your policy
sudo cp /etc/containers/policy.json.bak /etc/containers/policy.json
```

**Expected:** Pull fails with signature verification error.

### 3. bootc Switch Test

Before switching your main system, you can verify bootc will accept the image:

```bash
# Check current bootc status
sudo bootc status

# Preview the switch (dry run)
sudo bootc switch --dry-run \
  docker://ghcr.io/andreas-brandstrom/framwork-13-pro-bootc:desktop
```

**Expected:** No signature verification errors in output.

### 4. Full Switch and Reboot

When ready to switch to the registry image:

```bash
# Switch to signed registry image
sudo bootc switch \
  docker://ghcr.io/andreas-brandstrom/framwork-13-pro-bootc:desktop

# Reboot to apply
sudo systemctl reboot
```

After reboot:

```bash
# Verify you're running the registry image
sudo bootc status
```

Should show:
- Image from `ghcr.io/andreas-brandstrom/framwork-13-pro-bootc:desktop`
- Current state: running

## Troubleshooting

### "signature verification failed"

**Cause:** Image not signed or wrong public key

**Fix:**
```bash
# Verify signature
gh cosign verify --key docs/fw13-sign.pub <image>

# Check public key matches
sha256sum docs/fw13-sign.pub
sha256sum /etc/pki/fw13-sign.pub
```

### "policy rejected"

**Cause:** Policy.json syntax error or incorrect path

**Fix:**
```bash
# Validate JSON syntax
sudo python3 -m json.tool /etc/containers/policy.json

# Check file permissions
ls -la /etc/containers/policy.json
ls -la /etc/pki/fw13-sign.pub
```

### bootc upgrade fails after switch

**Cause:** New image not signed or signature verification failing

**Fix:**
```bash
# Check upgrade status
sudo bootc upgrade --check

# View detailed logs
sudo journalctl -u bootc -n 50
```

## Security Verification Checklist

- [ ] Public key is in `/etc/pki/fw13-sign.pub` (not in user home)
- [ ] Policy file is in `/etc/containers/policy.json`
- [ ] Policy has `reject` as default (fail-closed)
- [ ] Only your registry image is allowed
- [ ] Tested that unsigned images are rejected
- [ ] bootc status shows registry image after switch
- [ ] `bootc upgrade` works with new signed images

## Maintenance

### Updating the Public Key

If you regenerate the signing key:

```bash
# Update public key
sudo cp docs/fw13-sign.pub /etc/pki/fw13-sign.pub

# Verify
sudo bootc upgrade --check
```

### Viewing Trust Policy

```bash
# Current policy
cat /etc/containers/policy.json | python3 -m json.tool

# Effective policy for an image
podman pull --log-level debug <image> 2>&1 | grep -i policy
```

## Related

- [Phase 8: Registry Publishing](../README.md#phase-8--later-registry--signing)
- [Cosign documentation](https://docs.sigstore.dev/cosign/verify/)
- [bootc documentation](https://containers.github.io/bootc/)
