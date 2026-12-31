# Phase 1: CI/CD Pipeline

**Status**: Ready for implementation  
**Priority**: CRITICAL  
**Estimated Time**: 2-3 hours  
**Blocked by**: Sigstore key generation  

## Goal
Create a GitHub Actions workflow that builds, signs, and publishes the bootc image to ghcr.io on every push to main and version tags.

## Prerequisites

- [ ] Generate Sigstore key pair (`cosign generate-key-pair`)
- [ ] Add `SIGSTORE_PRIVATE_KEY` (base64 encoded) to GitHub repository secrets
- [ ] Commit `fw13-sign.pub` to repo (optional, for verification docs)

## Sigstore Key Generation Commands

```bash
# 1. Install cosign if not already installed
curl -O -L "https://github.com/sigstore/cosign/releases/latest/download/cosign-linux-amd64"
chmod +x cosign-linux-amd64
sudo mv cosign-linux-amd64 /usr/local/bin/cosign

# 2. Generate key pair
cosign generate-key-pair --output-key-prefix fw13-sign
# When prompted for password, press Enter for no password (or set one)

# 3. Base64 encode the private key for GitHub
cat fw13-sign.key | base64 -w0 > fw13-sign.key.b64

# 4. Add to GitHub Secrets:
# - Go to: https://github.com/YOUR_USERNAME/fw13/settings/secrets/actions
# - Click "New repository secret"
# - Name: SIGSTORE_PRIVATE_KEY
# - Value: Copy contents of fw13-sign.key.b64

# 5. Copy public key to docs (optional but recommended)
mkdir -p docs
cp fw13-sign.pub docs/
git add docs/fw13-sign.pub
git commit -m "Add Sigstore public key for image verification"

# 6. Securely delete private key files (they're now in GitHub Secrets)
shred -u fw13-sign.key fw13-sign.key.b64
```

## Tasks

### 1.1 Create GitHub Actions Workflow

**File**: `.github/workflows/build-bootc.yml`

**Workflow Requirements**:

#### Triggers
- `pull_request` to `main`: Build and lint only (no push)
- `push` to `main`: Build, lint, sign, and push with `:desktop`, `:latest`, and `:desktop-intune` tags
- `push` of tags matching `v*.*.*`: Build, lint, sign, and push with version tags

#### Build Matrix (Parallel)
Two variants built in parallel:
1. **desktop**: Standard image without Intune
2. **desktop-intune**: Image with Microsoft Intune support

#### Build Arguments
- `USERNAME=bootc-user` (placeholder, configured at install time)
- `FEDORA=44` (from Containerfile default)
- `WITH_INTUNE=1` (for intune variant only)

#### Validation
- Run `bootc container lint` on both variants
- Fail build if linting fails

#### Artifacts
- Save OCI archives as artifacts
- Retention: 90 days

#### Signing & Pushing (main branch and tags only)
- Login to ghcr.io using `GITHUB_TOKEN`
- Sign images with Sigstore: `cosign sign --key env://SIGSTORE_PRIVATE_KEY`
- Push with appropriate tags

#### Tag Strategy

| Git Ref | Standard Tags | Intune Tags |
|---------|--------------|-------------|
| `main` branch | `:desktop`, `:latest` | `:desktop-intune` |
| `v1.2.3` tag | `:desktop`, `:latest`, `:1.2.3`, `:1.2`, `:1` | `:desktop-intune` |

### 1.2 Test CI Pipeline

- [ ] Create test PR to verify build job works
- [ ] Verify both variants (desktop and desktop-intune) build in parallel
- [ ] Verify `bootc container lint` passes
- [ ] Check artifacts are saved correctly
- [ ] Verify no push occurs on PR (only build)

### 1.3 Test CD Pipeline

- [ ] Merge PR to main
- [ ] Verify images push to ghcr.io with correct tags
- [ ] Verify Sigstore signing succeeds (check GitHub Actions logs)
- [ ] Pull image locally and verify signature with `cosign verify`

## Verification Commands

After first successful push to main:

```bash
# Verify image is available
skopeo list-tags docker://ghcr.io/YOUR_USERNAME/fw13

# Verify signature (requires public key)
cosign verify --key docs/fw13-sign.pub \
  ghcr.io/YOUR_USERNAME/fw13:desktop

# Pull and inspect image
podman pull ghcr.io/YOUR_USERNAME/fw13:desktop
podman inspect ghcr.io/YOUR_USERNAME/fw13:desktop
```

## Success Criteria

- [ ] CI builds successfully on every PR without errors
- [ ] CD pushes signed images on merge to main
- [ ] Both desktop and desktop-intune variants build in parallel
- [ ] Images are verifiable with `cosign verify`
- [ ] Tagged releases create proper version tags (e.g., `v1.2.3` creates `:1.2.3`, `:1.2`, `:1`)
- [ ] Failed builds block merge (branch protection)

## Next Phase Trigger

Proceed to Phase 2 after:
- CI/CD pipeline is working reliably
- Images are successfully published to ghcr.io
- Both desktop and desktop-intune variants are available

## Notes

- The workflow uses Podman exclusively (bootc-native)
- Artifact retention is 90 days for CI artifacts, indefinite for registry images
- Sigstore key-based signing is used instead of keyless for better compatibility with bootc verification
- The `desktop` target is built, not `install` (which contains password hashes and is local-only)
