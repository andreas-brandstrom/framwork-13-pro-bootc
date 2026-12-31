---
type: Concept
title: Account Management
description: How user accounts work with systemd-sysusers and /etc merge
tags: [account, sysusers, bootc, persistence]
---

# Account Management

The account is declared via `systemd-sysusers` in `/usr/lib/sysusers.d/` rather than created with `useradd`.

## Why sysusers.d?

This file lives in `/usr`, not `/etc`, so it isn't subject to bootc's `/etc` 3-way merge on upgrade. Systemd-sysusers re-applies it at every boot, so the account exists on ANY image built from this Containerfile - including one pulled straight from a registry with no local build.

## Password Handling

**First Boot:**
1. The `install` stage creates the account with a baked-in password hash
2. Log in with this password
3. **Immediately set your real password:** `passwd`

**Why this matters:** Once your password is a genuine local edit (set via `passwd`), it keeps winning over anything rebaked into future images via the `/etc` 3-way merge.

**Desktop Stage:**
- `PASSWORD_HASH` is optional for `desktop` builds
- If you've already set a real password locally, it carries over automatically
- If building a `desktop` image for a system never logged into, you may want to provide `PASSWORD_HASH`

## Technical Details

The Containerfile generates two files:

```
/usr/lib/sysusers.d/10-${USERNAME}.conf
/usr/lib/tmpfiles.d/10-${USERNAME}-home.conf
```

These declare:
- User account with UID 1000
- Wheel group membership
- Home directory at `/var/home/${USERNAME}`

## Security Warning

A shared image published to a registry should NOT carry a personal password hash, even as an optional argument. Revisit this before Phase 8 (registry publishing).

## Related

- [Bootc Image Stages](bootc-stages.md)
- [Mutable State](mutable-state.md)
