# Setup guide

Base guide followed: [Minimal Fedora install with Niri + DuxShell (DankMaterialShell)](https://dev.to/pizidavi/minimal-fedora-install-with-niri-dankmaterialshell-34md) — adapted where noted. Everything below reflects what was actually run on this machine; all commands assume Fedora 45 x86_64 on the MacBookPro12,1.

## 1. Base system

Start from the **Fedora 45 Everything ISO** minimal install (no desktop groups), then tune dnf:

```ini
# /etc/dnf/dnf.conf
[main]
max_parallel_downloads=10
defaultyes=True
```

Enable RPM Fusion (needed for codecs and `steam` later):

```bash
sudo dnf install \
  https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm \
  https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm
```

Update everything:

```bash
sudo dnf group upgrade core
sudo dnf upgrade --refresh
```

Wi-Fi + core tools/firmware:

```bash
sudo dnf install NetworkManager-wifi wpa_supplicant
sudo systemctl enable --now NetworkManager
sudo dnf install bluez && sudo systemctl enable --now bluetooth   # BlueZ is NOT pulled in as a dep; without it: no bluetoothd, no bluetoothctl
sudo dnf install which wget curl pciutils usbutils linux-firmware fuse fuse-libs
sudo dnf install openssl bind-utils                  # openssl CLI + dig/nslookup (bind-utils)
sudo dnf install tree sponge                         # sponge is in moreutils
sudo dnf install rsync restic patch                  # file sync + backups + patch(1)
sudo dnf install xdg-user-dirs && xdg-user-dirs-update
```

## 2. Desktop: niri + DMS

> Deviation from the base guide: niri and DMS are installed as **dnf packages from COPRs**, not via the `install.duxlabs.dev` curl script. Same result, package-manager-managed.

```bash
sudo dnf copr enable duxlabs/dms
sudo dnf copr enable duxlabs/dux-repo
sudo dnf copr enable yalter/niri   # optional: newer niri builds than Fedora ships

sudo dnf install -y libwayland-server golang   # go toolchain for quickshell depssudo dnf install -y alacritty git accountsservice
sudo dnf install -y --setopt=install_weak_deps=False niri
sudo dnf install -y dms quickshell matugen
sudo dnf install -y dms dux-greeter            # greetd greeter
```

`niri` comes from the Fedora repos (the `yalter:niri` COPR is also enabled for newer builds). Set the graphical target and reboot:

```bash
sudo systemctl set-default graphical.target
```

## 3. Core functionality

Portals (screenshots, screencast, file picker):

```bash
sudo dnf install xdg-desktop-portal xdg-desktop-portal-gnome xdg-desktop-portal-gtk xdg-desktop-portal-wlr
```

Screenshot / screen-recording tools (in the ISO `%packages`; keybinds live in
the dotfiles at `~/.config/niri/dms/binds.kdl`):

```bash
sudo dnf install slurp wf-recorder
```

- Region screenshot: `Mod+Shift+S` (full: `Mod+Ctrl+Shift+S`, window:
  `Mod+Alt+Shift+S`) — opens the DMS screenshot UI; files land in
  `~/Pictures/Screenshots/` (niri `screenshot-path`).
- Screen recording: `Mod+Ctrl+V` toggles full-screen recording,
  `Mod+Ctrl+Shift+V` toggles region recording (drag a box with `slurp`).
  Press the same key again to stop; files land in `~/Videos/` as
  `Recording from <date>.mp4`. Video only, no audio. wf-recorder writes the
  file only on stop, so an empty `~/Videos` mid-recording is normal.

Keyring + PAM auto-unlock:

```bash
sudo dnf install gnome-keyring gnome-keyring-pam seahorse
sudo authselect enable-feature with-pam-gnome-keyring
```

SSH agent — use OpenSSH's own agent, not gcr-ssh-agent. gcr's passphrase
prompt (gcr-prompter) hangs indefinitely outside a GNOME session (e.g. niri),
and each hung prompt wedges every subsequent ssh sign request until the
stalled `ssh-add` children are killed. gnome-keyring still handles PAM
unlock and seahorse secrets; it just must not be the SSH agent. Note that
`gcr-ssh-agent.socket` may get enabled automatically when `gcr4` is pulled
in as a dependency — the disable command below undoes that.

```bash
systemctl --user enable --now ssh-agent.socket
systemctl --user disable --now gcr-ssh-agent.socket
mkdir -p ~/.config/systemd/user/ssh-agent.socket.d
printf '[Socket]\nExecStartPost=-/usr/bin/systemctl --user set-environment SSH_AUTH_SOCK=%%t/ssh-agent.socket\n' \
  > ~/.config/systemd/user/ssh-agent.socket.d/env.conf
```

Plus `export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/ssh-agent.socket"` in `~/.bashrc`
(handled by the dotfiles; the drop-in covers systemd user services).

Audio (PipeWire — verify user services after login):

```bash
sudo dnf install pipewire-pulseaudio pipewire-alsa wireplumber alsa-sof-firmware
systemctl --user enable --now pipewire pipewire-pulse wireplumber
```

GPU (Iris 655 iGPU — no dGPU on this unit):

```bash
sudo dnf install mesa-dri-drivers mesa-vulkan-drivers mesa-libGL mesa-demos
glxinfo | grep "OpenGL renderer"
```

## 4. Daily apps

```bash
sudo dnf install nautilus sushi nautilus-python      # file manager + quick preview
sudo dnf install gvfs-smb                            # SMB backend for nautilus network mounts (smb://)
sudo dnf swap ffmpeg-free ffmpeg --allowerasing      # full H.264 codecs (RPM Fusion)
sudo dnf install flatpak
flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
sudo dnf install gnome-disk-utility btrfs-assistant
sudo dnf install fastfetch gammastep
sudo dnf install cups cups-pk-helper && sudo systemctl enable --now cups
sudo dnf install power-profiles-daemon               # see ../macbook/ for power strategy
sudo dnf install tailscale && sudo systemctl enable --now tailscaled   # `sudo tailscale up` on first use
sudo dnf install rbw                                 # Bitwarden CLI (`rbw unlock` on first use)
sudo dnf install discord                             # RPM Fusion nonfree
```

## 5. Third-party layer

### Third-party dnf repos

```bash
# librewolf — repo file from https://librewolf.net/installation/ into /etc/yum.repos.d/librewolf.repo
sudo dnf install librewolf

# gh — GitHub CLI repo file into /etc/yum.repos.d/gh-cli.repo
sudo dnf install gh
```

### COPR packages

```bash
# Helium browser (official COPR from imput; no flatpak by design)
sudo dnf copr enable imput/helium
sudo dnf install helium-bin

# Flatseal is in the Fedora repos — dnf, not flatpak
sudo dnf install flatseal

# Gaming
sudo dnf install steam

# Prism Launcher (Minecraft) — g3tchoo/prismlauncher COPR
sudo dnf copr enable g3tchoo/prismlauncher
sudo dnf install prismlauncher

# Dev tools
sudo dnf install chezmoi zoxide rustup
sudo dnf install -y neovim python3-neovim fd-find
sudo dnf install rlwrap   # line-editing wrapper for `clj` (below); Fedora's own
                          # clojure package ships only a bare REPL wrapper — the
                          # official CLI is script-installed instead (see below)
```

### Script installs

```bash
# opencode
curl -fsSL https://opencode.ai/install | bash

# herdr — installed via its install script; re-run from the herdr project repo

# babashka — official installer, static binary into /usr/local/bin
curl -sLO https://raw.githubusercontent.com/babashka/babashka/master/install
chmod +x install && sudo ./install --dir /usr/local/bin && rm install

# leiningen — wrapper script into /usr/local/bin; first run downloads the
# standalone jar to ~/.lein/self-installs (per user)
sudo curl -o /usr/local/bin/lein https://raw.githubusercontent.com/technomancy/leiningen/stable/bin/lein
sudo chmod +x /usr/local/bin/lein
lein version   # triggers the jar download on first run

# Official Clojure CLI (`clj` / deps.edn tooling) — Fedora's clojure package
# ships only a bare REPL, so install the real CLI from Clojure's own installer.
# Pin the version; check https://clojure.org/releases/tools for the latest.
curl -O https://download.clojure.org/install/linux-install-1.12.8.1686.sh
chmod +x linux-install-1.12.8.1686.sh && sudo ./linux-install-1.12.8.1686.sh && rm linux-install-1.12.8.1686.sh
```

### chezmoi + dotfiles

```bash
chezmoi init --apply https://github.com/klaborda/dotfiles.git
```

### Flatpaks

```bash
flatpak install flathub com.vysp3r.ProtonPlus       # Proton/compat tool manager
flatpak install flathub it.mijorus.gearlever        # AppImage manager
flatpak install flathub md.obsidian.Obsidian
flatpak install flathub com.github.marktext.marktext
```

## 6. System automation

Unattended updates via dnf5:

```bash
sudo dnf install -y dnf5-plugin-automatic
```

`/etc/dnf/automatic.conf` (as configured on this machine):

```ini
[commands]
apply_updates = yes
download_updates = yes
upgrade_type = default
reboot = when-needed
```

```bash
sudo systemctl enable --now dnf5-automatic.timer
```

## 7. NFS automounts (Optimus NAS) — optional

> **Optional.** Only relevant on a LAN with the Optimus Synology NAS. Skip this
> whole section on any other machine — nothing else in this guide depends on
> these mounts, and absent fstab entries cost nothing.

Synology NAS at `Optimus.local` (192.168.86.5; SSH alias `optimus`, port 5678).
Two NFSv4.1 automounts via fstab — systemd generates the mount/automount units,
mounting happens on access only, so boot never blocks when the NAS is offline.
(Note: the mounts are `hard` — if the NAS disappears mid-use, processes touching
the mount hang until it returns; `sudo umount -fl /mnt/optimus/...` recovers.)

```ini
# /etc/fstab
Optimus.local:/volume1/MusicProduction        /mnt/optimus/MusicProduction        nfs  vers=4.1,noauto,x-systemd.automount,x-systemd.idle-timeout=600,_netdev  0  0
Optimus.local:/volume1/backup-klaborda-laptop /mnt/optimus/backup-klaborda-laptop nfs  vers=4.1,noauto,x-systemd.automount,x-systemd.idle-timeout=600,_netdev  0  0
```

Laptop side:

```bash
sudo dnf install nfs-utils nss-mdns avahi                    # NFS + Optimus.local (mDNS) resolution
sudo mkdir -p /mnt/optimus/MusicProduction /mnt/optimus/backup-klaborda-laptop
sudo systemctl daemon-reload                                 # generates the units from fstab
sudo systemctl start mnt-optimus-MusicProduction.automount \
  'mnt-optimus-backup\x2dklaborda\x2dlaptop.automount'       # dashes in paths become \x2d
```

> After any fstab change: `daemon-reload` regenerates the units, but fstab
> automounts are not auto-started until the next boot — start them explicitly.

NAS side (DSM 7.2 web UI):

- Control Panel → File Services → NFS: **Enable NFS service**, **Highest NFS protocol: NFSv4.1** (v4.1 fails with "Protocol not supported" if the NAS is left at v3).
- Control Panel → Shared Folders: `MusicProduction` exists; `backup-klaborda-laptop` is a dedicated backup share (created hidden, no recycle bin) — one per hostname, restic repo goes here.
- Per share → Edit → NFS Permissions → rule: host `192.168.86.0/255.255.255.0`, Read/Write, Squash **Map all users to admin** (solves laptop↔NAS UID mismatch), privileged ports on. The /24 rule covers the whole LAN, not just this host — accepted for a home network.
- Synology's CLI (`synonfs`) can only remove/restore NFS rules, not create them — rules live in DSM UI only. `/etc/exports` on the NAS is regenerated by DSM; never edit it directly.

Verify:

```bash
showmount -e Optimus.local          # both /volume1/... shares listed
systemctl list-automounts           # both /mnt/optimus/ units, 10min timeout
ls /mnt/optimus/MusicProduction     # triggers the mount (mount | grep optimus)
```

## 8. restic backup of laptop dirs to NAS — optional

Also optional, same NAS requirement as §7. Repo lives directly at
`/mnt/optimus/backup-klaborda-laptop`. Backs up `~/code ~/Documents ~/obsidian
~/Pictures ~/Wallpapers ~/Downloads`, excluding caches (`--exclude-caches`
respects `CACHEDIR.TAG`), `*.iso`, `node_modules`, `.cache`, `__pycache__`,
`.venv`, `target`, `.terraform`. `~/MusicProduction` is deliberately excluded —
the NAS share is the source of truth for those files.

Password + repo path live in `/etc/restic-laptop.env` (640 `root:klaborda`, not
in git). **Copy `RESTIC_PASSWORD` into a password manager — losing it means
losing all backups.**

```bash
sudo sh -c 'umask 077; p=$(head -c 24 /dev/urandom | base64); printf "RESTIC_REPOSITORY=/mnt/optimus/backup-klaborda-laptop\nRESTIC_PASSWORD=%s\n" "$p" > /etc/restic-laptop.env; chgrp klaborda /etc/restic-laptop.env; chmod 640 /etc/restic-laptop.env'
set -a; . /etc/restic-laptop.env; restic -r "$RESTIC_REPOSITORY" init
```

Units are chezmoi-managed (`dot_config/systemd/user/restic-laptop-*` in the
dotfiles repo): backup service + every-2h timer (`Persistent=true`), daily
cleanup timer running `forget --prune` with retention `--keep-last 7
--keep-hourly 24 --keep-daily 14 --keep-weekly 4 --keep-monthly 6`. Apply with
`chezmoi apply --source ~/.local/share/chezmoi <targets>`, then
`systemctl --user daemon-reload && systemctl --user enable --now
restic-laptop-backup.timer restic-laptop-cleanup.timer`.

Verify:

```bash
systemctl --user list-timers | grep restic
systemctl --user start restic-laptop-backup.service   # one manual run
restic -r /mnt/optimus/backup-klaborda-laptop snapshots
```

## 8. Build toolchain & X testing tools (install on demand)

> Not in the ISO. These are per-project build/test dependencies, cheap to
> install when a project needs them; keeping them out of `%packages` keeps
> the install lean. Recorded here so a fresh install can reproduce them.

```bash
# Build environment batch (2026-12-04): meson, Wine dev headers, XCB/DBus/systemd dev headers
sudo dnf install meson wine-devel libxcb-devel xcb-util-wm-devel dbus-devel

# X automation + nested-X testing (xdotool/wmctrl for window scripting;
# Xephyr gives a nested X server, openbox a lightweight WM to drive in it)
sudo dnf install xdotool wmctrl xorg-x11-server-Xephyr openbox
```
