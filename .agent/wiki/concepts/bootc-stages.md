---
type: Concept
title: Bootc Image Stages
description: The three Containerfile stages - common, install, and desktop
tags: [architecture, containerfile, build]
---

# Bootc Image Stages

The Containerfile defines three stages for bootstrapping the Framework 13 Pro.

## common Stage

Base layer shared by both `install` and `desktop`.

**Purpose:**
- NetworkManager and WiFi support
- LUKS/cryptsetup and TPM2 tools
- User account declaration via `systemd-sysusers`
- Updated kernel with initramfs supporting LUKS + TPM2

**Build Args:**
- `USERNAME` (required)
- `FEDORA` (optional, default: 44)

## install Stage

One-time bootstrap image used from the Live USB.

**Purpose:**
- Force-creates the user account at build time
- Bakes in an initial password hash for first login
- Used only to install the base system to disk

**Build Args:**
- `USERNAME` (required)
- `PASSWORD_HASH` (required) - from `openssl passwd -6`

**Important:** Never published to registry. Local-only.

## desktop Stage

The actual production system.

**Purpose:**
- Materializes the account at build time (so `/etc/passwd` has it)
- Full KDE desktop environment
- Fingerprint support (fprintd)
- GNOME Keyring for secrets
- Microsoft Edge (with optional Intune)
- Firefox and Flatpak support
- Zed editor and toolbox

**Build Args:**
- `USERNAME` (required)
- `PASSWORD_HASH` (optional - only if never logged in)
- `WITH_INTUNE` (optional) - Set to `1` for Intune Portal
- `FEDORA` (optional, default: 44)

## Build Command Reference

```bash
# Install stage (from Live USB)
sudo podman build --target install \
  --build-arg USERNAME="yourname" \
  --build-arg PASSWORD_HASH="$(openssl passwd -6)" \
  -t localhost/fw13:install .

# Desktop stage
sudo podman build --target desktop \
  --build-arg USERNAME="$USER" \
  -t localhost/fw13:desktop .
```

## Related

- [Account Management](account-management.md)
- [Mutable State](mutable-state.md)
- [Build Desktop Image](../procedures/build-desktop.md)
