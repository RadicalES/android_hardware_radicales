# hardware/radicales

Board-neutral vendor HALs shared by our Android 15 ports (Radxa ROCK 5, Raspberry Pi 5). Checked out at
`hardware/radicales` by the boards' local manifests.

| Path | What |
|---|---|
| `lights/ddc` | Lights HAL for HDMI/DisplayPort monitors: the backlight level goes to the monitor over DDC/CI |
| `remotesupport` | Remote support: on-demand Tailscale tailnet + network adb, opted in per product (#1, #2) |

## lights/ddc

External monitors have no Linux backlight device. Most accept brightness over DDC/CI instead: VESA MCCS
feature 0x10 (luminance), written over I2C address 0x37 on the display's DDC lines. This HAL
(`android.hardware.lights-service.ddc`, AIDL `android.hardware.light` V2) serves the BACKLIGHT light that
way.

- **Finding the monitor:** it lists the DRM connectors in `/sys/class/drm` and, for each connected one,
  follows its `ddc` link to the I2C bus. Only those buses are opened; a monitor must answer a DDC/CI
  luminance query to be used. Several monitors all get the same level, scaled to each one's range.
- **Writing:** a worker thread writes the latest level and drops the ones in between, so a slider drag
  turns into a few writes (each takes ~50 ms). The first level after boot is always written. After a failed
  write (unplugged monitor) it looks for monitors again, and at boot it keeps looking for a minute.
- **Level 0** (screen off) is ignored: the display output is off anyway, and a monitor left at its lowest
  level would stay dark through the next boot.

### Board integration

```make
# device.mk
PRODUCT_PACKAGES += android.hardware.lights-service.ddc

# BoardConfig.mk
BOARD_VENDOR_SEPOLICY_DIRS += hardware/radicales/lights/ddc/sepolicy
```

```
# ueventd.<board>.rc: the HAL runs as user system
/dev/i2c-*                0660   root       system

# sepolicy genfs_contexts: the board's DRM connector directories, e.g.
genfscon sysfs /devices/platform/display-subsystem/drm/card0/card0- u:object_r:sysfs_drm_connector:s0
```

The sepolicy declares `i2c_device` for `/dev/i2c-*`; a board must not declare it again.

The display controller's DDC adapter must pass plain I2C transfers to address 0x37. Some HDMI controllers'
built-in I2C masters do only EDID reads (RK3588's dw-hdmi-qp); the ROCK 5 runs the DDC pins on `i2c-gpio`
instead (see its device tree).

Check from a shell: `i2ctransfer -y <bus> w5@0x37 0x51 0x82 0x01 0x10 0xac`, then
`i2ctransfer -y <bus> r11@0x37`; bytes 7-8 of the reply are the maximum, 9-10 the current level.

## remotesupport

Remote support puts a device on a Tailscale tailnet on demand, so its network adb can be reached from a
support machine (Settings > Network & internet > Remote support; #1, #2).

| Path | What |
|---|---|
| `remotesupport.mk` | What a product inherits to ship remote support |
| `prebuilt/` | `tailscaled`, Tailscale's static arm64 build, stripped ([README](remotesupport/prebuilt/README.md), BSD-3-Clause) |
| `remotesupport.rc` | Runs `tailscaled` while `persist.sys.remote_support` is 1 |
| `sepolicy/` | system_ext policy: the `remotesupport` domain, and Settings' access to its config and socket |
| `tools/` | `remote-support-qr` (auth key → QR code), `update-tailscaled` (new prebuilt) |

### How it works

- **Settings** (our Settings fork, `network/remotesupport`): the user enters the auth key (typed or
  scanned) and turns remote support on. Settings writes `/data/misc/remotesupport/config.json` (key + the
  device name as host name, mode 600), turns on adb, and sets `persist.sys.remote_support=1`.
- **init** starts `tailscaled`:
  - userspace networking, so no tun device and no routes on the device;
  - state in memory, so the device is an ephemeral node and leaves the tailnet when turned off.

  A connection to its tailnet address goes to the same port on loopback, so `adb connect <name>:5555`
  works from the tailnet.
- **Status:** Settings reads it from `tailscaled`'s LocalAPI socket.
- **Off:** turning it off stops `tailscaled`. adb stays as the user left it.
- **Who can connect:** the tailnet's access policy decides who reaches the device, and adb still needs
  a key the device trusts.

### Adding it to a product

```make
$(call inherit-product, hardware/radicales/remotesupport/remotesupport.mk)
```

- **Board:** nothing to add. The file contexts match `/system_ext` both as its own partition and as
  `/system/system_ext`.
- **Settings:** shows the page only when `/system_ext/bin/tailscaled` exists. A product without this
  line has no page and no `tailscaled`.
- **Architecture:** arm64 only (the prebuilt).

### Auth key as a QR code

Typing a 60-character auth key on a kiosk is impractical. Settings can scan it instead: **Scan auth key
QR code** uses the first back-facing camera, which on a kiosk is the document scanner. Lay the phone
showing the code face down on the scanner glass.

To make the code (needs `qrencode`: `sudo apt install qrencode`):

```
remotesupport/tools/remote-support-qr                 # asks for the key, writes ./remote-support-key.png
remotesupport/tools/remote-support-qr -o key.png -t   # other file name, also show it in the terminal
```

The key is read from a hidden prompt or stdin, never from the command line. The PNG holds the key in plain
form: share it only with the people setting up remote support. Use a tagged key (e.g. `tag:<product>`),
pre-approved and ephemeral, so devices join locked down and leave when remote support is turned off.

## License

Apache 2.0, see [LICENSE](LICENSE).
