# Agent Wiki

Knowledge base for the Framework 13 Pro bootc project using Open Knowledge Format (OKF) v0.2.

## Architecture & Concepts

* [Bootc Image Stages](concepts/bootc-stages.md) - Containerfile stage definitions
* [Account Management](concepts/account-management.md) - sysusers.d and password handling
* [TPM2 Enrollment](concepts/tpm2-enrollment.md) - Disk encryption with TPM2
* [Mutable State](concepts/mutable-state.md) - What lives in /var vs image

## Procedures

* [Build Desktop Image](procedures/build-desktop.md) - Building and upgrading
* [Configure Zed IDE](procedures/configure-zed.md) - Zed + opencode integration
* [Setup Gnome Keyring](procedures/setup-keyring.md) - Required for Edge/Intune
* [Publish to Registry](procedures/publish-registry.md) - Signing and publishing

## Troubleshooting

* [TPM2 Unlock Fails](troubleshooting/tpm2-unlock.md) - Recovery after firmware updates
* [Intune Installation](troubleshooting/intune-install.md) - Dependency issues
* [TLS in Toolboxes](troubleshooting/tls-toolboxes.md) - Certificate handling
* [Session History](troubleshooting/session-history.md) - Querying past conversations

## Log

See [log.md](log.md) for update history.
