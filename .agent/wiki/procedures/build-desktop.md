---
type: Procedure
title: Build Desktop Image
description: Building, upgrading, and rolling back the bootc desktop image
tags: [build, procedure, bootc, upgrade]
---

# Build Desktop Image

## Prerequisites

- Must run on the bootc host (not in a toolbox/container)
- `podman` and `bootc` installed
- Sudo access

## Build

```bash
cd ~/fw13  # or wherever your repo is

sudo podman build --target desktop \
  --build-arg USERNAME="$USER" \
  -t localhost/fw13:desktop .
```

## With Intune

```bash
sudo podman build --target desktop \
  --build-arg WITH_INTUNE=1 \
  --build-arg USERNAME="$USER" \
  --build-arg PASSWORD_HASH="$(openssl passwd -6)" \
  -t localhost/fw13:desktop .
```

**Note:** Intune is officially unsupported on Fedora. See [Intune Installation Issues](../troubleshooting/intune-install.md).

## Upgrade

```bash
sudo bootc upgrade
sudo systemctl reboot
```

## Rollback

If the new image fails to boot:

```bash
# From previous deployment
sudo bootc rollback
sudo systemctl reboot
```

Or select the older entry manually in the GRUB menu without changing the default.

## Check Status

```bash
sudo bootc status
sudo bootc list
```

## Building from Within a Toolbox

If you must build from inside a toolbox, use the host's podman socket:

```bash
# On host (one-time)
systemctl --user enable --now podman.socket

# In toolbox
export CONTAINER_HOST=unix:///run/user/1000/podman/podman.sock
sudo podman build ...
```

## Related

- [Bootc Image Stages](../concepts/bootc-stages.md)
- [Publish to Registry](publish-registry.md)
- [Intune Installation Issues](../troubleshooting/intune-install.md)
