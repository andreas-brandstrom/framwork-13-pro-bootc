---
type: Troubleshooting
title: Intune Installation Issues
description: Handling Intune Portal installation failures on Fedora
tags: [troubleshooting, intune, edge, dependencies, rhel]
---

# Intune Installation Issues

**Important:** Microsoft Intune Portal is **officially unsupported on Fedora**. It only supports RHEL 9/10 and Ubuntu.

## The Problem

Intune has dependencies that may not resolve on Fedora 44, even from the RHEL 9 repository.

## Containerfile Fallback

The Containerfile uses a fallback approach:

1. First tries: `dnf -y install intune-portal`
2. If dependencies fail: Downloads RPM directly from Microsoft
3. Installs with `--nodeps` to bypass dependency checking

## Build Errors

If you see:
```
Failed to resolve the transaction:
No match for argument: intune-portal
```

Or dependency errors, the Containerfile should automatically fall back to direct RPM download.

## Manual Installation (After Boot)

If the Containerfile approach fails, install manually:

```bash
# Download latest RPM
LATEST=$(curl -sL https://packages.microsoft.com/rhel/9/prod/Packages/i/ | \
  grep -o 'intune-portal-[0-9.]*-1.el9.x86_64.rpm' | sort -V | tail -1)

curl -fsSL "https://packages.microsoft.com/rhel/9/prod/Packages/i/$LATEST" \
  -o /tmp/intune-portal.rpm

# Install with or without deps
sudo dnf install /tmp/intune-portal.rpm
# or
sudo rpm -ivh /tmp/intune-portal.rpm --nodeps
```

## Corporate Compliance

**Check with your IT department** before relying on Intune:
- A Fedora/KDE client may violate organizational compliance policies
- Microsoft's Linux client officially targets Ubuntu/RHEL with GNOME
- Enrollment or compliance checks may fail

## Gnome Keyring Required

Intune requires the "Login" keyring to persist auth tokens. See [Setup Gnome Keyring](../procedures/setup-keyring.md).

## Related

- [Setup Gnome Keyring](../procedures/setup-keyring.md)
- [Build Desktop Image](../procedures/build-desktop.md)
