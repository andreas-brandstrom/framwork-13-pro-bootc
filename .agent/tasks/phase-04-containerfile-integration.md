# Phase 4: Containerfile Integration

**Status**: Pending Phase 3 completion  
**Priority**: HIGH  
**Estimated Time**: 2-3 hours  
**Depends on**: Phase 3 (First-Boot Rust Service)  

## Goal
Integrate the firstboot-config Rust service into the Containerfile as a multi-stage build.

## Prerequisites

- [ ] Phase 3 firstboot-config binary builds successfully
- [ ] Rust project compiles in release mode without warnings
- [ ] Systemd service file is tested and working

## Tasks

### 4.1 Update Containerfile

**File**: `Containerfile`

Add a multi-stage build to compile firstboot-config and include it in the desktop stage.

#### Changes Required

**1. Add Builder Stage** (after FROM lines, before desktop stage):

```dockerfile
# ---------- firstboot-builder: compile firstboot-config ----------
FROM rust:1.75 AS firstboot-builder
WORKDIR /build
COPY firstboot-config/Cargo.toml firstboot-config/Cargo.lock ./
COPY firstboot-config/src ./src
RUN cargo build --release
```

**2. Update Desktop Stage** to include firstboot-config:

Add these lines to the `desktop` stage, before `RUN bootc container lint`:

```dockerfile
# Install firstboot-config service
COPY --from=firstboot-builder /build/target/release/firstboot-config /usr/libexec/firstboot-config
COPY firstboot-config/systemd/firstboot-config.service /usr/lib/systemd/system/
RUN systemctl enable firstboot-config.service && \
    mkdir -p /etc/firstboot /etc/sysusers.d
```

### 4.2 Verify Integration Points

#### File Locations
- [ ] Binary: `/usr/libexec/firstboot-config` (executable)
- [ ] Service: `/usr/lib/systemd/system/firstboot-config.service`
- [ ] Config dir: `/etc/firstboot/` (created)
- [ ] Sysusers dir: `/etc/sysusers.d/` (already exists, ensure writable)

#### Service Enablement
- [ ] Service is enabled: `systemctl enable firstboot-config.service`
- [ ] Service will start on first boot
- [ ] Service will self-disable after completion

### 4.3 Test Build Locally

```bash
# Build the image locally
sudo podman build --target desktop \
  --build-arg USERNAME=bootc-user \
  -t localhost/fw13:desktop .

# Verify firstboot-config is present
sudo podman run --rm localhost/fw13:desktop \
  test -x /usr/libexec/firstboot-config && echo "Binary present"

# Verify service is enabled
sudo podman run --rm localhost/fw13:desktop \
  systemctl is-enabled firstboot-config.service

# Run bootc lint
sudo podman run --rm localhost/fw13:desktop \
  bootc container lint
```

### 4.4 Update CI Pipeline

#### Verify Workflow Compatibility
- [ ] CI workflow builds multi-stage Containerfile successfully
- [ ] Build times are acceptable (Rust compilation adds time)
- [ ] Both desktop and desktop-intune variants build correctly
- [ ] No regressions in existing desktop functionality

#### Potential Optimizations (if build is slow)
- [ ] Cache Rust dependencies between builds
- [ ] Use pre-built binary (alternative: commit compiled binary to repo)

### 4.5 Test End-to-End

#### Create Test Config
```bash
# On Live USB, before bootc install
mkdir -p /mnt/target/etc/firstboot/
cat > /mnt/target/etc/firstboot/config.yaml <<'EOF'
version: "1.0"
user:
  username: "testuser"
system:
  hostname: "test-fw13"
EOF
chmod 600 /mnt/target/etc/firstboot/config.yaml
```

#### Test Install
- [ ] Install image with injected config
- [ ] Boot system
- [ ] Verify firstboot-config.service runs
- [ ] Verify user "testuser" is created
- [ ] Verify hostname is "test-fw13"
- [ ] Verify service is disabled after completion
- [ ] Verify second boot skips firstboot-config

### 4.6 Update Install Documentation

Document the new install process with firstboot config injection:

**Modified Phase 3 from README**:

```bash
# After mounting partitions, create firstboot config
mkdir -p /mnt/target/etc/firstboot/
cat > /mnt/target/etc/firstboot/config.yaml <<'EOF'
version: "1.0"
user:
  username: "yourname"
system:
  hostname: "fw13-pro"
EOF
chmod 600 /mnt/target/etc/firstboot/config.yaml

# Then run bootc install (config gets copied into the image)
sudo podman run --rm --privileged --pid=host \
  --security-opt label=type:unconfined_t \
  -v /dev:/dev \
  -v /var/lib/containers:/var/lib/containers \
  -v /mnt/target:/target \
  localhost/fw13:install \
  bootc install to-filesystem \
    --karg=rd.luks.name=${LUKS_UUID}=root_crypt \
    --karg=rd.luks.options=${LUKS_UUID}=tpm2-device=auto \
    /target
```

## Success Criteria

- [ ] Containerfile builds successfully in CI
- [ ] firstboot-config binary is present in image at `/usr/libexec/firstboot-config`
- [ ] Systemd service is enabled and will run on first boot
- [ ] `bootc container lint` passes without new warnings
- [ ] No regressions in existing desktop functionality
- [ ] Build time increase is acceptable (< 5 minutes additional)
- [ ] End-to-end test passes (install → boot → configured user)

## Rollback Plan

If issues arise:

1. **Build fails**: Check Rust toolchain version, dependencies
2. **Service doesn't run**: Verify systemd service file syntax
3. **Config not applied**: Check file permissions on /etc/firstboot/
4. **Quick revert**: Remove firstboot-config COPY lines from Containerfile

## Next Phase Trigger

Proceed to Phase 5 when:
- Containerfile builds successfully with firstboot-config
- CI pipeline works without issues
- End-to-end test confirms correct behavior
- Both desktop and desktop-intune variants include the service

## Notes

- Multi-stage build keeps final image size small (only binary, not Rust toolchain)
- The firstboot-config binary is small (< 5MB typically) and adds minimal overhead
- Consider caching `/usr/local/cargo/registry` in CI for faster builds
- If build times are problematic, consider pre-building the binary and committing it

## Alternative: Pre-built Binary

If multi-stage build is too slow, alternative approach:

```bash
# Build locally and commit binary
cd firstboot-config
cargo build --release
cp target/release/firstboot-config ../bin/
cd ..
git add bin/firstboot-config
git commit -m "Add pre-built firstboot-config binary"

# Then in Containerfile, simply COPY the binary
COPY bin/firstboot-config /usr/libexec/
```

This avoids Rust compilation in CI but requires manual binary updates when code changes.
