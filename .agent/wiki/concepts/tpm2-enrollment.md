---
type: Concept
title: TPM2 Enrollment
description: Disk encryption with TPM2 auto-unlock bound to PCR 7 (Secure Boot)
tags: [encryption, tpm2, luks, security]
---

# TPM2 Enrollment

The system uses LUKS disk encryption with TPM2 for automatic unlock at boot.

## Enrollment Process

After the desktop boots successfully:

```bash
# 1. Enroll recovery key (write this down!)
sudo systemd-cryptenroll --recovery-key /dev/nvme0n1p3

# 2. Bind to TPM2 (PCR 7 only - Secure Boot state)
sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7 /dev/nvme0n1p3
```

## Why PCR 7 Only?

PCR 7 tracks Secure Boot state. Using only PCR 7 (not PCR 0) means:
- ✅ Firmware updates don't break unlock
- ✅ Kernel updates don't break unlock
- ❌ Disabling Secure Boot breaks unlock (by design)

## Verify Enrollment

```bash
sudo systemd-cryptenroll /dev/nvme0n1p3
```

Expected slots:
- `0` password (LUKS passphrase)
- `1` recovery
- `2` tpm2

## Recovery

If TPM2 unlock fails (passphrase prompt appears):

1. **Check Secure Boot status:**
   ```bash
   mokutil --sb-state
   ```

2. **If Secure Boot disabled:** Re-enable in BIOS (F2 at boot)

3. **If Secure Boot still enabled:**
   ```bash
   sudo systemd-cryptenroll --wipe-slot=tpm2 --tpm2-device=auto --tpm2-pcrs=7 /dev/nvme0n1p3
   ```

## Common Causes of TPM2 Failure

- Secure Boot disabled in BIOS
- Firmware updates that reset BIOS settings
- Changing Secure Boot keys
- Fingerprint reader firmware updates (can reset BIOS)

## Related

- [TPM2 Unlock Fails](../troubleshooting/tpm2-unlock.md)
