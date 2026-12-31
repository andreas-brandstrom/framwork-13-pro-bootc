---
type: Procedure
title: Publish to Registry
description: Signing and publishing the desktop image to a container registry
tags: [registry, publish, signing, sigstore, procedure]
---

# Publish to Registry

Once the base system is stable, publish `desktop` to a registry.

## Generate Signing Key

```bash
skopeo generate-sigstore-key --output-prefix fw13-sign
```

**Backup:**
- Keep `fw13-sign.private` outside any image
- Keep `fw13-sign.pub` for the laptop's trust policy

## Build and Push

```bash
# Build
sudo podman build --target desktop \
  --build-arg USERNAME="$USER" \
  -t localhost/fw13:desktop .

# Login and push signed
sudo podman login ghcr.io
sudo podman push --sign-by-sigstore-private-key ./fw13-sign.private \
  localhost/fw13:desktop docker://ghcr.io/YOU/fw13:desktop
```

## Trust Policy

On the laptop, install the public key and configure registry trust:

1. Install `fw13-sign.pub`
2. Add policy (`/etc/containers/policy.json`)
3. Add registry configuration (`/etc/containers/registries.d/*.yaml`)

Test unsigned images are rejected.

## Switch to Registry Image

```bash
sudo bootc switch docker://ghcr.io/YOU/fw13:desktop
sudo systemctl reboot
```

After this, `sudo bootc upgrade` pulls new signed builds automatically.

## Security Notes

- Never publish `install` stage (contains password hash)
- Don't include personal passwords in published `desktop` images
- Verify with IT before using custom images for work

## Related

- [README.md](../../README.md) Phase 8
