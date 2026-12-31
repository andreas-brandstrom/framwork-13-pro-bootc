# Phase 2: Testing Infrastructure

**Status**: Pending Phase 1 completion  
**Priority**: HIGH  
**Estimated Time**: 1-2 hours  
**Depends on**: Phase 1 (CI/CD Pipeline)  

## Goal
Enhance the CI pipeline with comprehensive validation and testing to catch issues early.

## Prerequisites

- [ ] Phase 1 CI/CD pipeline working
- [ ] Images successfully building and pushing to ghcr.io

## Tasks

### 2.1 Enhanced Image Validation

#### bootc Compliance Checks
- [ ] Ensure `bootc container lint` is run on both variants
- [ ] Fail build on any lint warnings that indicate bootc incompatibilities
- [ ] Document any expected/suppressed warnings

#### Image Metadata Validation
- [ ] Verify image has correct labels (org.opencontainers.image.*)
- [ ] Check image architecture is x86_64
- [ ] Verify base image is from quay.io/fedora/fedora-bootc:44

#### Size and Layer Checks
- [ ] Add image size monitoring (warn if > threshold)
- [ ] Check layer count (too many layers = inefficient)
- [ ] Verify no duplicate layers

### 2.2 Security Scanning (Optional but Recommended)

#### Container Vulnerability Scanning
- [ ] Integrate Trivy or Grype into CI pipeline
- [ ] Scan both desktop and desktop-intune variants
- [ ] Configure severity thresholds:
  - CRITICAL: Fail build
  - HIGH: Warn (don't fail, but notify)
  - MEDIUM/LOW: Report only

#### Implementation Example
```yaml
- name: Scan image with Trivy
  uses: aquasecurity/trivy-action@master
  with:
    image-ref: localhost/fw13:desktop
    severity: CRITICAL,HIGH
    exit-code: '1'
    ignore-unfixed: true
```

### 2.3 Smoke Tests

#### Basic Functionality Tests
- [ ] Verify systemd services can be listed (no syntax errors in service files)
- [ ] Check that required packages are installed
- [ ] Validate sysusers.d configurations are valid

#### Test Matrix
- [ ] Test with different Podman versions (if feasible)
- [ ] Test build reproducibility (same inputs = same output hash)

### 2.4 Build Performance Optimization

#### Caching Strategy
- [ ] Implement layer caching in GitHub Actions
- [ ] Cache dnf packages between builds
- [ ] Measure and optimize build times

#### Parallelization
- [ ] Both variants (desktop, desktop-intune) already build in parallel
- [ ] Ensure resource limits are appropriate for parallel builds

## Success Criteria

- [ ] All PRs must pass validation tests before merge
- [ ] Security scans report no critical vulnerabilities
- [ ] Build fails fast on validation errors (fail early)
- [ ] Build times are reasonable (< 30 minutes)
- [ ] Images are reproducible (consistent hashes for same inputs)

## Testing Commands

```bash
# Local testing of validation
podman build --target desktop -t localhost/fw13:desktop .
podman run --rm localhost/fw13:desktop bootc container lint

# Image inspection
podman inspect localhost/fw13:desktop

# Layer analysis
podman history localhost/fw13:desktop
```

## Next Phase Trigger

Proceed to Phase 3 when:
- Testing infrastructure is reliable
- Security scanning is configured
- Build times are optimized
- All tests pass consistently

## Notes

- Keep testing fast - long test times discourage frequent commits
- Fail fast - run quick checks (lint, syntax) before slow checks (security scan)
- Document any intentional exceptions to security rules
- Consider scheduled scans (nightly) in addition to per-build scans
