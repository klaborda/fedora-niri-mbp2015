# Custom installer ISO (lorax + kickstart)

Goal: an ISO built from the **Fedora 45 Everything** netinstall that installs
this exact system — the packages in [`../setup/README.md`](../setup/README.md)
plus RPM Fusion and the COPRs — unattended via [`ks.cfg`](ks.cfg).

This is an **installer ISO**, not a live ISO: it boots Anaconda, applies the
kickstart, and installs to disk. Post-install user-level steps (chezmoi,
opencode, herdr) stay in `setup/` and run on first login.

## Prerequisites

```bash
sudo dnf install -y lorax pykickstart   # already done on this machine
```

1. Edit `ks.cfg` and resolve every `TODO`:
   - timezone
   - `TODO_USER` (appears in `%post` and in the `user`/`sshkey` lines)
   - target disk policy (`clearpart --all --initlabel` **wipes every disk** —
     adjust `clearpart`/`autopart` if that's not what you want)
   - replace the placeholder SSH key
2. Get the Fedora 45 Everything ISO:
   `https://download.fedoraproject.org/pub/fedora/linux/releases/45/Everything/x86_64/iso/`
3. Validate: `ksvalidator booting/ks.cfg`

## Build the ISO

Recommended path: overlay the kickstart onto the stock Everything ISO with
`mkksiso` (ships with lorax). Fast, and the ISO's boot structure stays stock —
which is what keeps Ventoy happy. `mkksiso` also updates the boot entries
itself: when you `--add` a kickstart it sets `inst.ks` to point at it, so no
manual `--cmdline` is needed.

```bash
mkdir -p out

sudo mkksiso \
  --add booting/ks.cfg \
  Fedora-Everything-netinst-x86_64-45*.iso \
  out/f45-mbp-niri.iso
```

Or just run `./build-iso.sh`, which does the validation, TODO guard, ISO
fetch and mkksiso call in one step.

<details>
<summary>Alternative: full lorax rebuild</summary>

You can also rebuild the boot.iso from scratch with lorax
(`sudo lorax -p Fedora -v 45 -r 45 --isolib out --iso-only ...`), then run
`mkksiso` on the result. It only makes sense if you need to modify the
installer environment itself; for package selection the kickstart overlay is
equivalent and minutes faster.

</details>

## Ventoy 1.1.18

The `mkksiso` output boots from Ventoy like any stock Fedora ISO (GRUB2 boot
mode is the default and works). Two caveats:

1. **Secure Boot**: a custom-built ISO has no Fedora-signed shim. Either
   disable Secure Boot in the MBP's firmware (hold Option at boot → firmware
   settings) or enroll keys through Ventoy's Secure Boot support (the
   `ENROLL_KEY` flow on first boot).
2. **Never relabel the ISO.** `inst.ks=hd:LABEL:<VOLLABEL>` — and Anaconda's
   stage2 lookup — resolve against the volume label set at build time. Rename
   the *file* freely; do not change the ISO label.

## Verify

1. Copy `f45-mbp-niri.iso` to a Ventoy USB stick.
2. Boot → Ventoy menu → select the ISO (GRUB2 mode).
3. Anaconda starts in text mode and applies the kickstart without prompting
   (aside from the placeholders you left).
4. After install + reboot: greetd → niri with DMS; `rpm -q niri dms
   helium-bin` matches the versions in `../setup/README.md`; `flatpak
   remotes` shows flathub.
