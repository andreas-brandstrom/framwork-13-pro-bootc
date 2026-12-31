---
type: Troubleshooting
title: TPM2 Unlock Fails
description: Recovery when TPM2 auto-unlock stops working after firmware updates
tags: [troubleshooting, tpm2, luks, firmware, secure-boot]
---

# TPM2 Unlock Fails

**Symptom:** LUKS passphrase prompt appears at boot instead of automatic unlock

## Quick Diagnosis

```bash
# Check Secure Boot status
mokutil --sb-state

# Check TPM slots
sudo systemd-cryptenroll /dev/nvme0n1p3
```

## Common Causes

- Secure Boot disabled in BIOS
- Firmware updates that reset BIOS settings
- Changing Secure Boot keys
- Fingerprint reader firmware updates

## Recovery

### If Secure Boot Disabled

1. Reboot and press **F2**
2. Navigate to **Security → Secure Boot**
3. Enable Secure Boot
4. Save and exit
5. At next boot, enter LUKS passphrase
6. Once booted, re-enroll TPM:
   ```bash
   sudo systemd-cryptenroll --wipe-slot=tpm2 --tpm2-device=auto --tpm2-pcrs=7 /dev/nvme0n1p3
   ```

### If Secure Boot Still Enabled

Just re-enroll:
```bash
sudo systemd-cryptenroll --wipe-slot=tpm2 --tpm2-device=auto --tpm2-pcrs=7 /dev/nvme0n1p3
```

## Prevention

PCR 7 (Secure Boot state) is used instead of PCR 0 (firmware) specifically so firmware updates don't break unlock. However, some firmware updates reset Secure Boot settings entirely.

**Before firmware updates:**
- Note current Secure Boot state
- Have LUKS passphrase ready
- Have recovery key available

## Related

- [TPM2 Enrollment](../concepts/tpm2-enrollment.md)
