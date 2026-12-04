# MacBook Pro 2015 — Mac-specific setup

Everything here is specific to the MacBookPro12,1 (13" Early 2015, Broadwell).
Anything not yet confirmed working on this unit is marked **verify on your unit**.

## Wi-Fi (brcmfmac) + suspend

The BCM43602 Wi-Fi card uses the `brcmfmac` driver. The known failure mode on
this generation: after suspend/resume the firmware does not come back and the
interface disappears until a full reboot. The fix is to unload the module
before sleep and reload it after resume, plus restarting NetworkManager.

Modern kernels split brcmfmac into firmware-variant sub-modules; this card
loads `brcmfmac_wcc`, which holds a reference on `brcmfmac` — unloading
`brcmfmac` alone fails with "Module brcmfmac is in use", so both are listed.

Two systemd units, in this directory, installed as root into
`/etc/systemd/system/`: [`wifi-pre-sleep.service`](wifi-pre-sleep.service)
unloads the module before sleep,
[`wifi-post-resume.service`](wifi-post-resume.service) reloads it and restarts
NetworkManager after resume. Install and enable them:

```bash
sudo cp wifi-pre-sleep.service wifi-post-resume.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable wifi-pre-sleep.service wifi-post-resume.service
```

Note: no `--now` on the enable — starting `wifi-pre-sleep.service` directly
runs `modprobe -r brcmfmac` and kills Wi-Fi on the spot. The units only fire
from `sleep.target`.

Both units use `/usr/bin/modprobe` — confirm it exists on your unit
(`command -v modprobe`), then test a suspend/resume cycle:

```bash
command -v modprobe
systemctl suspend   # then wake and check: nmcli device status
```

**verify on your unit**: if resume still drops the connection, add a second
`ExecStart=/usr/bin/nmcli networking off` + `on` pair to the resume unit.

## Bluetooth

The BT half of the BCM43602 combo shows up as a separate USB device
(`05ac:8290`, Apple Bluetooth Host Controller). The kernel side works with no
extra steps: `btusb` binds it automatically and `hci0` comes up as a BCM20703.

The only thing a minimal install misses is the userspace stack — `bluez-libs`
gets pulled in as a dependency but `bluez` itself does not, so there is no
`bluetoothd` and no `bluetoothctl`. Fix:

```bash
sudo dnf install bluez
sudo systemctl enable --now bluetooth
```

Pairing a mouse: `bluetoothctl` → `power on`, `scan on`, then `pair`/`trust`/`connect` on the device address.

Gotcha: DMS (quickshell) decides whether Bluetooth exists at session start.
If `bluez` is installed mid-session, the DMS panel still shows no Bluetooth
until the shell restarts: `systemctl --user restart dms.service`. Fresh ISO
installs are unaffected since `bluez` is in the kickstart `%packages`.

**Open question (hold until observed)**: BT devices may drop on suspend/resume,
the same class of bug as the brcmfmac Wi-Fi issue above. Not seen yet on this
unit. If the mouse stops working after a wake, check `rfkill list` and
`bluetoothctl info <mac>` for `Connected: no` before reaching for a
resume hook analogous to `wifi-post-resume.service`.

## Power saving

`power-profiles-daemon` is installed (it's what DMS exposes in its UI). The
alternative for laptop battery life is TLP — but **the two conflict**: TLP
ships its own profiler daemon and you must mask/disable
`power-profiles-daemon` first.

| | power-profiles-daemon | TLP |
|---|---|---|
| Integration | native, DMS-aware | better battery tuning (USB autosuspend, charge thresholds) |
| Switch cost | none | `sudo systemctl disable --now power-profiles-daemon` first |

Stick with `power-profiles-daemon` unless measured battery life is
unsatisfactory; then:

```bash
sudo dnf install tlp
sudo systemctl disable --now power-profiles-daemon
sudo systemctl enable --now tlp
```

**verify on your unit**: check the active profile with `powerprofilesctl`.

## Keyboard (hid_apple)

Apple keyboards route through `hid_apple`. Two useful module options:

```bash
# /etc/modprobe.d/hid_apple.conf
options hid_apple fnmode=2        # F-keys act as F-keys by default
options hid_apple iso_layout=0    # keep physical ANSI layout mapping
```

Apply without reboot: `sudo mkinitcpio -P` is Arch-only — on Fedora run
`sudo dracut -f` to regenerate the initramfs (the option must be available
early for the built-in keyboard). **verify on your unit** after reboot:
`cat /sys/module/hid_apple/parameters/fnmode`.

## Fan and backlight

- Fan control goes through `applesmc` (loads automatically). If you want
  fan-curve control, `mbpfan` is the tool — not installed on this unit.
  **verify on your unit** before relying on it.
- Screen backlight is standard `intel_backlight` — niri/DMS brightness
  controls work without extra packages.
