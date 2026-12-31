# Phase 3: First-Boot Rust Service

**Status**: Pending Phase 1-2 completion  
**Priority**: HIGH  
**Estimated Time**: 4-6 hours  
**Depends on**: Phase 1 (CI/CD Pipeline), Phase 2 (Testing)  

## Goal
Create a Rust-based systemd service that configures the system on first boot: creates the real user account, sets the hostname, and self-disables.

## Prerequisites

- [ ] Rust toolchain installed (1.75 or later)
- [ ] Understanding of systemd-sysusers mechanism
- [ ] Phase 1 CI/CD pipeline working (so we can test the built image)

## Architecture

```
First Boot Flow:
1. System boots from CI-built image (with placeholder bootc-user)
2. firstboot-config.service runs (Condition: no /etc/sysusers.d/90-firstboot-*.conf)
3. Service reads /etc/firstboot/config.yaml
4. Service creates /etc/sysusers.d/90-firstboot-{username}.conf
5. Service runs systemd-sysusers to create user
6. Service sets hostname via hostnamectl
7. Service creates completion marker (the sysusers.d file itself)
8. Service self-disables
9. System is ready with real user configured
```

## Tasks

### 3.1 Create Rust Project Structure

**Directory**: `firstboot-config/`

**Files to Create**:

```
firstboot-config/
├── Cargo.toml
├── src/
│   ├── main.rs          # Entry point, CLI parsing
│   ├── cli.rs           # clap-based argument parsing
│   ├── config.rs        # YAML config deserialization
│   ├── user.rs          # sysusers.d file generation
│   ├── hostname.rs      # hostnamectl wrapper
│   └── state.rs         # Completion tracking helpers
└── systemd/
    └── firstboot-config.service
```

### 3.2 Implement Core Components

#### 3.2.1 Configuration Schema (config.rs)

```rust
#[derive(Debug, Deserialize)]
pub struct Config {
    pub version: String,
    pub user: UserConfig,
    pub system: SystemConfig,
}

#[derive(Debug, Deserialize)]
pub struct UserConfig {
    pub username: String,
}

#[derive(Debug, Deserialize)]
pub struct SystemConfig {
    pub hostname: String,
}
```

**Configuration File** (`/etc/firstboot/config.yaml`):
```yaml
version: "1.0"
user:
  username: "yourname"
system:
  hostname: "fw13-pro"
```

#### 3.2.2 CLI Parsing (cli.rs)

Support arguments:
- `--config PATH`: Specify config file path (default: `/etc/firstboot/config.yaml`)
- `--validate`: Validate config syntax without applying changes
- `--check`: Check if already completed (exit 0 if yes, 1 if no)
- `--help`, `--version`: Standard help

#### 3.2.3 User Creation (user.rs)

Implementation details:
- Generate sysusers.d file: `/etc/sysusers.d/90-firstboot-{username}.conf`
- Content format:
  ```
  u {username} 1000 "{username}" /var/home/{username} /bin/bash
  m {username} wheel
  ```
- Run `systemd-sysusers` to apply
- Generate tmpfiles.d for home directory: `/etc/tmpfiles.d/90-firstboot-{username}.conf`
- Content format:
  ```
  d /var/home/{username} 0700 {username} {username} - -
  ```

#### 3.2.4 Hostname Setting (hostname.rs)

- Use `hostnamectl set-hostname {hostname}`
- Verify hostname was set correctly
- Handle errors gracefully

#### 3.2.5 State Management (state.rs)

**Completion Detection**:
- Check: `Path::new("/etc/sysusers.d/90-firstboot-{username}.conf").exists()`
- The existence of the sysusers.d file serves as the completion marker
- This persists across bootc upgrades (bootc merges /etc)

**Idempotency**:
- If user already exists: skip with warning
- If config already applied: exit successfully with "already configured" message

### 3.3 Error Handling

**Error Scenarios**:

1. **Invalid YAML**: Parse error with line number, exit code 1
2. **Missing required fields**: Clear message about what's missing, exit code 1
3. **Invalid username**: Check against system username rules, exit code 1
4. **Invalid hostname**: Check against hostname rules, exit code 1
5. **Permission denied**: Must run as root, exit code 1
6. **User already exists**: Skip with warning, exit code 0 (idempotent)
7. **systemd-sysusers failure**: Include stderr in error message, exit code 1

**Error Message Format**:
```
ERROR: [context] message
Suggestion: [how to fix]
```

### 3.4 Systemd Service

**File**: `firstboot-config/systemd/firstboot-config.service`

```ini
[Unit]
Description=First Boot Configuration Service
After=systemd-sysusers.service systemd-tmpfiles-setup.service
Before=display-manager.service
ConditionPathExists=!/etc/sysusers.d/90-firstboot-*.conf

[Service]
Type=oneshot
ExecStart=/usr/libexec/firstboot-config
ExecStartPost=/bin/systemctl disable firstboot-config.service
StandardOutput=journal
StandardError=journal
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
```

### 3.5 Testing

#### Unit Tests
- [ ] Config parsing tests
- [ ] Username validation tests
- [ ] Hostname validation tests
- [ ] State detection tests

#### Integration Tests
- [ ] Test with systemd-nspawn container
- [ ] Test on VM with full boot
- [ ] Test re-run behavior (should skip)
- [ ] Test without config file (should fail gracefully)

#### Manual Testing
```bash
# Build the binary
cd firstboot-config
cargo build --release

# Test validation
./target/release/firstboot-config --validate --config test-config.yaml

# Test check mode
./target/release/firstboot-config --check
```

## Cargo.toml Template

```toml
[package]
name = "firstboot-config"
version = "1.0.0"
edition = "2021"
authors = ["Your Name <you@example.com>"]
description = "First-boot configuration service for bootc images"
license = "MIT OR Apache-2.0"

[dependencies]
anyhow = "1.0"
clap = { version = "4.4", features = ["derive"] }
serde = { version = "1.0", features = ["derive"] }
serde_yaml = "0.9"
tracing = "0.1"
tracing-subscriber = { version = "0.3", features = ["env-filter"] }

[dev-dependencies]
tempfile = "3.8"

[profile.release]
opt-level = 3
lto = true
strip = true
```

## Success Criteria

- [ ] Service compiles without warnings in release mode
- [ ] `--validate` flag works for pre-install config checking
- [ ] User creation works on first boot with systemd-sysusers
- [ ] Hostname is set correctly via hostnamectl
- [ ] Service self-disables after successful completion
- [ ] Idempotent - can run multiple times safely
- [ ] Completion state persists across bootc upgrades
- [ ] Clear error messages for all failure scenarios
- [ ] Binary size is reasonable (< 10MB)

## Manual Re-run Procedure

Document for users:

```bash
# To re-run firstboot-config (e.g., after changing config):

# 1. Remove the existing configuration
sudo rm /etc/sysusers.d/90-firstboot-*.conf
sudo rm /etc/tmpfiles.d/90-firstboot-*.conf

# 2. Update the config file
sudoedit /etc/firstboot/config.yaml

# 3. Re-enable and start the service
sudo systemctl enable firstboot-config.service
sudo systemctl start firstboot-config.service

# 4. Check status
sudo systemctl status firstboot-config.service
sudo journalctl -u firstboot-config.service
```

## Next Phase Trigger

Proceed to Phase 4 when:
- firstboot-config compiles successfully
- All tests pass
- Manual testing confirms correct behavior
- Service is ready for Containerfile integration

## Future Extensions

This architecture supports future enhancements:
- SOPS encryption for sensitive config
- Dotfiles management via OCI artifacts
- Declarative package installation
- Flatpak management
- GitOps-style configuration

## Notes

- Use `/etc/sysusers.d/` (not `/usr/lib/sysusers.d/`) for persistence across upgrades
- The service intentionally runs as root (required for sysusers)
- Security scope is limited to /etc/firstboot/ and /etc/sysusers.d/
- Keep the binary small and fast (boot time matters)
