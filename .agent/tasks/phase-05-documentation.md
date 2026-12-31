# Phase 5: Documentation

**Status**: Pending Phase 1-4 completion  
**Priority**: MEDIUM  
**Estimated Time**: 3-4 hours  
**Depends on**: Phase 1-4 (All implementation complete)  

## Goal
Create comprehensive documentation for the CI/CD pipeline, first-boot configuration, and registry-based workflows.

## Prerequisites

- [ ] Phase 1: CI/CD pipeline working and publishing images
- [ ] Phase 2: Testing infrastructure complete
- [ ] Phase 3: firstboot-config service implemented
- [ ] Phase 4: Containerfile integration complete
- [ ] End-to-end test passed successfully

## Tasks

### 5.1 Update README.md

**Sections to Update**:

#### 5.1.1 Add CI/CD Badge
Add near top of README:
```markdown
[![Build and Publish](https://github.com/YOUR_USERNAME/fw13/actions/workflows/build-bootc.yml/badge.svg)](https://github.com/YOUR_USERNAME/fw13/actions/workflows/build-bootc.yml)
```

#### 5.1.2 Update Phase 3 (Install)

Add firstboot config injection step:

```markdown
## Phase 3 — Install to the encrypted disk (with firstboot config)

Before running `bootc install`, create the firstboot configuration:

```bash
# Create firstboot config with your username and hostname
mkdir -p /mnt/target/etc/firstboot/
cat > /mnt/target/etc/firstboot/config.yaml <<'EOF'
version: "1.0"
user:
  username: "yourname"
system:
  hostname: "fw13-pro"
EOF
chmod 600 /mnt/target/etc/firstboot/config.yaml
```

Then proceed with bootc install as usual...
```

#### 5.1.3 Add New Section: Registry-Based Updates

After "Day-to-day updates" section, add:

```markdown
## Registry-Based Updates (After Phase 8)

Once you've switched to the CI-built image from ghcr.io:

```bash
# Check for updates
sudo bootc upgrade

# If updates available, reboot to apply
sudo systemctl reboot

# Verify running image
sudo bootc status
```

The firstboot configuration from your original install persists across all upgrades via bootc's /etc merge.
```

#### 5.1.4 Update Phase 8 (Registry Publishing)

Replace manual build/push instructions with:

```markdown
## Phase 8 — Registry Publishing (Automated via CI)

Images are now automatically built and published by GitHub Actions.

### Trust Policy Setup (One-time on laptop)

1. Download the public signing key:
   ```bash
   sudo curl -o /etc/pki/fw13-sign.pub \
     https://raw.githubusercontent.com/YOUR_USERNAME/fw13/main/docs/fw13-sign.pub
   ```

2. Configure container policy (`/etc/containers/policy.json`):
   ```json
   {
     "default": [{"type": "reject"}],
     "transports": {
       "docker": {
         "ghcr.io/YOUR_USERNAME/fw13": [
           {
             "type": "sigstoreSigned",
             "keyPath": "/etc/pki/fw13-sign.pub",
             "signedIdentity": {"type": "matchRepository"}
           }
         ]
       }
     }
   }
   ```

3. Switch to registry image:
   ```bash
   sudo bootc switch docker://ghcr.io/YOUR_USERNAME/fw13:desktop
   sudo systemctl reboot
   ```
```

### 5.2 Create docs/first-boot.md

**New File**: `docs/first-boot.md`

**Sections**:

#### Overview
- What firstboot-config does
- When it runs
- How it knows if it's already completed

#### Configuration Format

```yaml
version: "1.0"           # Config version (required)
user:
  username: "yourname"   # Your desired username (required)
system:
  hostname: "fw13-pro"   # Your desired hostname (required)
```

#### Validation

```bash
# Validate config syntax before installing
sudo podman run --rm -v /path/to/config.yaml:/etc/firstboot/config.yaml:ro \
  ghcr.io/YOUR_USERNAME/fw13:desktop \
  /usr/libexec/firstboot-config --validate --config /etc/firstboot/config.yaml
```

#### Troubleshooting

**Service didn't run:**
- Check if marker file exists: `ls /etc/sysusers.d/90-firstboot-*.conf`
- Check service status: `systemctl status firstboot-config.service`
- Check logs: `journalctl -u firstboot-config.service`

**Config errors:**
- Invalid YAML syntax
- Missing required fields
- Invalid username/hostname format

**Manual re-run:**
```bash
sudo rm /etc/sysusers.d/90-firstboot-*.conf
sudo systemctl enable firstboot-config.service
sudo systemctl start firstboot-config.service
```

### 5.3 Create docs/cicd.md

**New File**: `docs/cicd.md`

**Sections**:

#### Overview
- How the CI/CD pipeline works
- What triggers builds
- Image variants (desktop, desktop-intune)

#### Build Process
1. PR triggers: Build only (validation)
2. Merge to main: Build, sign, push with `:latest`
3. Tag push: Build, sign, push with version tags

#### Available Images

| Tag | Description |
|-----|-------------|
| `:desktop` | Standard KDE desktop image |
| `:latest` | Alias for `:desktop` |
| `:desktop-intune` | Desktop with Microsoft Intune support |
| `:1.2.3` | Specific version |
| `:1.2` | Minor version (gets patch updates) |
| `:1` | Major version (gets minor and patch updates) |

#### Verification

```bash
# List available tags
skopeo list-tags docker://ghcr.io/YOUR_USERNAME/fw13

# Verify image signature
cosign verify --key docs/fw13-sign.pub \
  ghcr.io/YOUR_USERNAME/fw13:desktop

# Pull specific version
sudo bootc switch docker://ghcr.io/YOUR_USERNAME/fw13:1.2.3
```

#### Local Development

How to build locally and test:
```bash
sudo podman build --target desktop \
  --build-arg USERNAME=bootc-user \
  -t localhost/fw13:desktop .
```

### 5.4 Create docs/sigstore-setup.md

**New File**: `docs/sigstore-setup.md`

Complete guide for setting up Sigstore signing:

1. Installing cosign
2. Generating key pair
3. Adding to GitHub Secrets
4. Committing public key
5. Verifying signatures locally

### 5.5 Update Agent Wiki

#### 5.5.1 Create Wiki Concept Page

**File**: `.agent/wiki/concepts/firstboot-config.md`

- Architecture overview
- Why /etc/sysusers.d/ is used (persistence across upgrades)
- Security model
- Extension points for future features

#### 5.5.2 Update Existing Procedure Pages

Update:
- `build-desktop.md`: Mention firstboot-config
- `publish-registry.md`: Now automated via CI
- `install-encrypted-disk.md`: New Phase 3 with config injection

#### 5.5.3 Add Troubleshooting Entry

**File**: `.agent/wiki/troubleshooting/firstboot-config.md`

Common issues and solutions:
- Config not found
- Service didn't run
- User not created
- Wrong username after upgrade

#### 5.5.4 Update Wiki Index

Add links to new documentation in `.agent/wiki/index.md`

### 5.6 Create CHANGELOG.md

**New File**: `CHANGELOG.md`

Track versions and changes:

```markdown
# Changelog

## [1.0.0] - YYYY-MM-DD

### Added
- Automated CI/CD pipeline with GitHub Actions
- Sigstore signing for all images
- firstboot-config service for user creation
- Registry publishing to ghcr.io
- Support for versioned releases

### Changed
- Updated install process to include firstboot configuration
- Images now use placeholder username (configured at install time)

### Security
- Images are now signed with Sigstore
- Unsigned images are rejected by trust policy
```

## Success Criteria

- [ ] README.md accurately reflects new install process
- [ ] New user can follow docs to install from CI-built image
- [ ] Sigstore verification steps are clear and tested
- [ ] Troubleshooting covers common first-boot failures
- [ ] All documentation links work correctly
- [ ] Wiki is updated and organized
- [ ] CHANGELOG.md tracks initial release

## Documentation Review Checklist

- [ ] No broken links (use `markdown-link-check` if available)
- [ ] All code examples are tested and working
- [ ] Screenshots/commands are up to date
- [ ] Version numbers are correct
- [ ] GitHub usernames/URLs are correct

## Notes

- Keep documentation concise but complete
- Use consistent formatting (follow existing style)
- Include both quick start and detailed reference
- Document assumptions (e.g., user knows how to use GitHub)
- Consider adding a FAQ section for common questions

## Future Documentation Enhancements

- Video walkthrough of install process
- Automated documentation testing
- Multi-language support (if needed)
- API documentation for firstboot-config (if it becomes a library)
