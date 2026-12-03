# MacBook Pro 2015 — Mac-specific setup

Everything here is specific to the MacBookPro12,1 (13" Early 2015, Broadwell).
Anything not yet confirmed working on this unit is marked **verify on your unit**.

## Wi-Fi (brcmfmac) + suspend

The BCM43602 Wi-Fi card uses the `brcmfmac` driver. The known failure mode on
this generation: after suspend/resume the firmware does not come back and the
interface disappears until a full reboot. The fix is to unload the module
before sleep and reload it after resume, plus restarting NetworkManager.

Two systemd units, installed as root:

`/etc/systemd/system/wifi-pre-sleep.service`

```ini
[Unit]
Description=Unload brcmfmac before sleep
Before=sleep.target
WantedBy=sleep.target

[Service]
Type=oneshot
ExecStart=/usr/sbin/modprobe -r brcmfmac

[Install]
WantedBy=sleep.target
```

`/etc/systemd/system/wifi-post-resume.service`

```ini
[Unit]
Description=Reload brcmfmac and NetworkManager after resume
After=suspend.target hibernate.target hybrid-sleep.target suspend-then-hibernate.target

[Service]
Type=oneshot
ExecStart=/usr/sbin/modprobe brcmfmac
ExecStart=/usr/bin/systemctl restart NetworkManager

[Install]
WantedBy=sleep.target
```

Enable both:

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now wifi-pre-sleep.service wifi-post-resume.service
```

Verify the module path first (`modinfo -n brcmfmac` may be `/lib/modules/...`
instead of `/usr/sbin/`) and test a suspend/resume cycle:

```bash
modinfo -n brcmfmac
systemctl suspend   # then wake and check: nmcli device status
```

**verify on your unit**: if resume still drops the connection, add a second
`ExecStart=/usr/bin/nmcli networking off` + `on` pair to the resume unit.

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
