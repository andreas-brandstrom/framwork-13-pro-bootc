---
type: Procedure
title: Setup Gnome Keyring
description: Creating the Login keyring required for Edge and Intune
tags: [keyring, gnome, edge, intune, procedure]
---

# Setup Gnome Keyring

**Required for:** Edge/Intune to persist authentication tokens

## Steps

1. **Log in with password** (not fingerprint)
   - This allows PAM to unlock the keyring automatically

2. **Open Seahorse** (Passwords and Keys)
   - Find in application menu or run `seahorse`

3. **Create "Login" keyring**
   - File → New → Password Keyring
   - Name: **Login** (exactly this name)
   - Password: Match your Linux login password

4. **Set as default**
   - Right-click "Login" keyring
   - Select "Set as default"

5. **Verify auto-unlock**
   - Log out
   - Log back in with password
   - Check Seahorse - "Login" should show as unlocked

## Why This Matters

Intune Portal stores Microsoft Entra auth tokens in the default keyring. Without it:
- Login flow appears to work
- Tokens fail to persist
- Forced to re-authenticate on every launch

## Hybrid Setup: Gnome-Keyring for Edge, KWallet for Everything Else

The Containerfile is configured so:
- **KDE Wallet** remains the system default
- **Edge** with `--password-store=gnome-libsecret` specifically requests gnome-keyring
- **Intune Portal** uses gnome-keyring via Edge

To achieve this:
1. Create the "Login" keyring as above
2. Keep KWallet as your daily password manager
3. Only Edge/Intune use gnome-keyring

## Troubleshooting

If the GLib assertion error appears:
```
g_main_context_pop_thread_default: assertion 'stack != NULL' failed
```

The "Login" keyring doesn't exist or isn't the default. Repeat steps above.

## Related

- [Intune Installation Issues](../troubleshooting/intune-install.md)
