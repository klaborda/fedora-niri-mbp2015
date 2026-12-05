# fedora-niri-mbp2015

Reproducible setup for a minimal Fedora 45 install running the
[niri](https://github.com/YaLTeR/niri) Wayland compositor with
[DMS (DankMaterialShell)](https://github.com/AvengeMedia/DankMaterialShell)
on a MacBook Pro 2015.

## Machine facts

| Spec | Value |
| --- | --- |
| Model | MacBookPro12,1 (13", Early 2015) |
| CPU | Intel Core i5-5257U (Broadwell, Iris 655) |
| OS | Fedora 45, x86_64 |
| Compositor | niri 26.04 (Fedora package) |
| Shell | DMS 2.1.2 + quickshell 0.3.2 via `copr:duxlabs:dms` / `copr:duxlabs:dux-repo` |
| Login | greetd 0.10.3 + dux-greeter 2.1.2 |

## Layout

| Folder | Covers |
| --- | --- |
| [`setup/`](setup/README.md) | Full system setup from a minimal Everything-ISO install: dnf/RPM Fusion base, niri + DMS, portals/audio/keyring, daily apps, third-party layer (chezmoi, COPRs, flatpaks), auto-updates |
| [`macbook/`](macbook/README.md) | Mac-specific quirks: brcmfmac Wi-Fi + suspend hooks, power saving, keyboard, fan |
| [`booting/`](booting/README.md) | Building a custom Fedora 45 installer ISO with lorax + kickstart, seeded with the packages installed here; notes for booting it from Ventoy |
