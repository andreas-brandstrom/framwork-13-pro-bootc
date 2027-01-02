ARG FEDORA=44
ARG USERNAME

# ---------- common: shared base + declarative account, no password ----------
FROM quay.io/fedora/fedora-bootc:${FEDORA} AS common
ARG USERNAME

# Network, LUKS + TPM2 support in the initramfs
# Sync to Fedora's current `updates` repo rather than trusting whatever
# snapshot the base image was pinned to -- this is what actually keeps
# kernel/firmware pair (and everything else) current on every future
# rebuild, not just this one.
RUN dnf -y update && dnf clean all

RUN dnf -y install NetworkManager-wifi NetworkManager-tui cryptsetup \
        tpm2-tools tpm2-tss authselect openssl linux-firmware \
        iwlwifi-mvm-firmware git && \
    dnf clean all
RUN mkdir -p /usr/lib/dracut/dracut.conf.d && \
    echo 'add_dracutmodules+=" crypt tpm2-tss "' > /usr/lib/dracut/dracut.conf.d/60-luks-tpm2.conf && \
    kver=$(cd /usr/lib/modules && ls -1 | sort -V | tail -1) && \
    dracut -vf --no-hostonly --kver "$kver" "/usr/lib/modules/$kver/initramfs.img"

# Declare the interactive user account via systemd-sysusers rather than
# useradd. This file lives in /usr, not /etc, so it isn't subject to
# bootc's /etc 3-way merge on upgrade: systemd-sysusers re-applies it at
# every boot, so the account exists on ANY image built FROM this stage --
# including a bare `desktop` image pulled straight from a registry with
# no local build. sysusers.d never sets a password; that's handled
# separately (see the `install` stage, and `passwd` after first login).
RUN test -n "$USERNAME" && \
    mkdir -p /usr/lib/sysusers.d /usr/lib/tmpfiles.d && \
    printf 'u %s 1000 "%s" /var/home/%s /bin/bash\nm %s wheel\n' \
      "$USERNAME" "$USERNAME" "$USERNAME" "$USERNAME" \
      > "/usr/lib/sysusers.d/10-${USERNAME}.conf" && \
    printf 'd /var/home/%s 0700 %s %s - -\n' \
      "$USERNAME" "$USERNAME" "$USERNAME" \
      > "/usr/lib/tmpfiles.d/10-${USERNAME}-home.conf"


# ---------- install: one-time Live USB bootstrap image. Local only, never published. ----------
FROM common AS install
ARG USERNAME
ARG PASSWORD_HASH
# Force-create the account now (systemd-sysusers normally runs at boot,
# not build time) so we can bake in a password to get through the very
# first login. Replace this password with `passwd` after first boot --
# from then on it's a local edit that survives every future switch.
RUN test -n "$USERNAME" && test -n "$PASSWORD_HASH" && \
    systemd-sysusers && \
    usermod -p "$PASSWORD_HASH" "$USERNAME"
RUN bootc container lint


# ---------- desktop: the real system. Same image whether built locally or published. ----------
FROM common AS desktop
ARG USERNAME
ARG PASSWORD_HASH
# Materialize the account now (not just via sysusers.d at boot) so this
# image's own default /etc/passwd actually has it -- unconditionally,
# regardless of whether a password is supplied. Without this, the first
# switch away from `install` treats your account as "unmodified" and
# adopts this image's (accountless) default wholesale, wiping it rather
# than just resetting the password.
#
# The password itself is optional here: if you've already set a real
# password locally (on `install`, or on a prior `desktop` boot), that's a
# genuine local edit and keeps winning over anything rebaked here, so
# there's no need to keep passing PASSWORD_HASH on every rebuild. It's
# only required for a `desktop` image nothing has ever logged into yet.
RUN test -n "$USERNAME" && \
    systemd-sysusers && \
    if [ -n "$PASSWORD_HASH" ]; then usermod -p "$PASSWORD_HASH" "$USERNAME"; fi

# KDE Plasma, fingerprint, keyring
# Using sddm rather than Fedora 44's new default (plasmalogin): extensive
# live debugging showed plasmalogin failing to start correctly in
# different, inconsistent ways across boots (clean login rejection, a
# crash after the greeter loaded, and not reaching the greeter at all) --
# symptomatic of immature, still-settling packaging rather than anything
# fixable in this Containerfile. sddm is mature and well-tested. --force
# is needed because plasmalogin's own package already claims the
# display-manager.service symlink by default.
RUN dnf -y group install kde-desktop && \
    dnf -y install sddm fprintd fprintd-pam gnome-keyring gnome-keyring-pam libsecret seahorse && \
    dnf clean all

RUN systemctl enable --force sddm.service && \
    systemctl set-default graphical.target && \
    (authselect select local with-fingerprint with-pam-gnome-keyring --force || \
     authselect select sssd  with-fingerprint with-pam-gnome-keyring --force)

# Enable gnome-keyring systemd user socket for Edge/Intune on-demand use
RUN systemctl --global enable gnome-keyring-daemon.socket 2>/dev/null || true

# Bitwarden biometric authentication policy for PolicyKit
RUN wget -q -O /usr/share/polkit-1/actions/com.bitwarden.Bitwarden.policy \
    https://raw.githubusercontent.com/bitwarden/clients/main/apps/desktop/resources/com.bitwarden.desktop.policy && \
    chown root:root /usr/share/polkit-1/actions/com.bitwarden.Bitwarden.policy && \
    chmod 644 /usr/share/polkit-1/actions/com.bitwarden.Bitwarden.policy && \
    chcon system_u:object_r:usr_t:s0 /usr/share/polkit-1/actions/com.bitwarden.Bitwarden.policy 2>/dev/null || true

# Microsoft Edge (+ optional Intune). Microsoft packages install to /opt,
# which bootc doesn't update, so relocate them into /usr.
ARG WITH_INTUNE=0
RUN mkdir -p /var/opt && \
    rpm --import https://packages.microsoft.com/keys/microsoft.asc && \
    printf '[microsoft-edge]\nname=Microsoft Edge\nbaseurl=https://packages.microsoft.com/yumrepos/edge\nenabled=1\ngpgcheck=1\ngpgkey=https://packages.microsoft.com/keys/microsoft.asc\n' > /etc/yum.repos.d/microsoft-edge.repo && \
    dnf -y install microsoft-edge-stable && \
    if [ "$WITH_INTUNE" = "1" ]; then \
      echo "Installing Intune Portal from Microsoft RHEL 9 repository..." && \
      curl -fsSL "https://packages.microsoft.com/keys/microsoft.asc" -o /etc/pki/rpm-gpg/RPM-GPG-KEY-microsoft-prod && \
      rpm --import /etc/pki/rpm-gpg/RPM-GPG-KEY-microsoft-prod && \
      printf '[microsoft-rhel9-prod]\nname=Microsoft RHEL 9 Production\nbaseurl=https://packages.microsoft.com/rhel/9/prod/\nenabled=1\ngpgcheck=1\ngpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-microsoft-prod\nsslverify=1\n' > /etc/yum.repos.d/microsoft-rhel9-prod.repo && \
      dnf -y install intune-portal || { echo "Intune has broken dependencies on Fedora - installing without dependency check..."; \
        curl -fsSL "https://packages.microsoft.com/rhel/9/prod/Packages/i/intune-portal-1.2610.8-1.el9.x86_64.rpm" -o /tmp/intune-portal.rpm && \
        rpm -ivh /tmp/intune-portal.rpm --nodeps; }; \
    fi && \
    dnf clean all && \
    if [ -d /var/opt/microsoft ]; then \
      mkdir -p /usr/lib/opt && mv /var/opt/microsoft /usr/lib/opt/microsoft && \
      printf 'd /var/opt 0755 root root -\nL+ /var/opt/microsoft - - - - /usr/lib/opt/microsoft\n' > /usr/lib/tmpfiles.d/microsoft-opt.conf; \
    fi

# Base desktop apps. Bitwarden is deliberately NOT baked in here -- it's
# a Flatpak, and Flatpak app *installs* are per-system mutable state that
# belongs in /var, not image content in /usr. Just install the `flatpak`
# package itself (real /usr content); the Flathub *remote* has to be
# added live on the running system instead (see README) -- `flatpak
# remote-add` writes into /var/lib/flatpak, and bootc only seeds an
# image's /var on the very first-ever deployment, so adding it here would
# silently do nothing on any later deployment like this one. Firefox is a
# normal RPM, so it's baked in directly.
RUN dnf -y install firefox flatpak && \
    dnf clean all

# Developer tools. Language toolchains (Node, Rust, etc.) deliberately
# don't go here -- see the toolbox/devcontainer note in the README. opencode
# also deliberately isn't installed here -- it lives inside a `toolbox`
# instead (see README), so it can freely install/manage its own tooling
# without ever touching this image, and so its filesystem view matches
# Zed's exactly for ACP sessions. Zed has no official Fedora repo; using
# a community COPR that's tracking Fedora 44 (verify it's still current
# before relying on it long-term).
RUN dnf -y install 'dnf5-command(copr)' && \
    dnf -y copr enable myriad-sun/zed && \
    dnf -y install zed toolbox && \
    dnf clean all

# Trust configuration for signed bootc images
# Include policy.json, registries.d config, and public key in the image
COPY docs/fw13-sign.pub /etc/pki/fw13-sign.pub
COPY containers/policy.json /etc/containers/policy.json
COPY containers/registries.d/ghcr-fw13.yaml /etc/containers/registries.d/ghcr-fw13.yaml

RUN bootc container lint
