---
type: Concept
title: Mutable State
description: What configuration lives in /var and persists across upgrades vs what must be in the image
tags: [bootc, persistence, var, state]
---

# Mutable State

bootc maintains an immutable `/usr` (from the container image) and a mutable `/var` (persistent local state).

## What Lives in /var (Configure After Boot)

These are intentionally NOT in the Containerfile and must be configured on the running system:

### Flatpak
```bash
# Add remote (must be done live)
sudo flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo

# Install apps (persist automatically)
flatpak install flathub com.bitwarden.desktop
```

### Toolboxes
```bash
# Create (stores in /var/lib/containers)
toolbox create dev

# Enter and install
toolbox enter dev
dnf install nodejs cargo
```

### Gnome Keyring
```bash
# Must create "Login" keyring manually in Seahorse
# Set password to match login password
# Set as default keyring
```

### User Password
```bash
# Set with passwd - survives upgrades via /etc merge
passwd
```

## What Lives in /usr (Must Be in Image)

- All RPM packages
- System configuration in `/usr/lib`, `/usr/share`, `/usr/etc`
- `sysusers.d` and `tmpfiles.d` definitions
- Kernel and initramfs
- Desktop files and application launchers

## Why bootc Only Seeds /var on First Deployment

The Containerfile's `/var` content only applies on the very first-ever deployment. Subsequent deployments (upgrades) do NOT re-seed `/var`.

This means:
- ✅ Add Flatpak remote once → survives forever
- ✅ Install Flatpak apps → persist automatically
- ✅ Change password → survives upgrades
- ❌ Adding Flatpak remote in Containerfile → only works on fresh install

## Related

- [Bootc Image Stages](bootc-stages.md)
- [Account Management](account-management.md)
- [Setup Gnome Keyring](../procedures/setup-keyring.md)
