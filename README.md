<p align="center">
  <img src="docs/menu.png" alt="GSI Flash Tool 2.1 main menu with the MediaTek and Android sections and tool status" width="900" />
</p>

<h1 align="center">GSI Flash Tool 2.1</h1>

<p align="center">
  Windows console toolkit that keeps MediaTek partition work, GSI installation,<br />
  root images and Transsion debloat in one menu.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/platform-Windows%2010%2F11%20x64-0078D4?style=flat-square" alt="Windows 10/11 x64" />
  <img src="https://img.shields.io/badge/version-2.1-0A84FF?style=flat-square" alt="Version 2.1" />
  <img src="https://img.shields.io/badge/antumbra-2.0.0-8B5CF6?style=flat-square" alt="antumbra 2.0.0" />
  <img src="https://img.shields.io/badge/platform--tools-37.0.1-3DDC84?style=flat-square" alt="Android platform-tools 37.0.1" />
  <img src="https://img.shields.io/badge/license-MIT-2ea44f?style=flat-square" alt="MIT license" />
</p>

<p align="center">
  <a href="../../releases">Releases</a> &nbsp;·&nbsp;
  <a href="#features">Features</a> &nbsp;·&nbsp;
  <a href="#download">Download</a> &nbsp;·&nbsp;
  <a href="#quick-start">Quick start</a> &nbsp;·&nbsp;
  <a href="#menu-map">Menu map</a> &nbsp;·&nbsp;
  <a href="#faq">FAQ</a>
</p>

---

## Overview

GSI Flash Tool is a single console window for the jobs that otherwise need three
different programs: a MediaTek Download Agent session, a Fastboot session and an
ADB session. The menu drives the bundled `antumbra` 2.0.0 CLI for BROM and
preloader work, and the bundled Android platform-tools 37.0.1 for everything
that runs in Android or the bootloader.

It is a portable folder. There is no installer, no service and no background
process. The menu script itself is readable, at
`Flash Tool V2.1\flash_tool_V2_1.bat` and 1,617 lines, so every command the tool
runs can be checked before it runs.

## Features

| Area | What it does |
| --- | --- |
| **Partition table** | Read the GPT through the Download Agent and list every partition. |
| **Backup** | Read all partitions to a folder, skipping `userdata`. |
| **Single partition** | Read or write one named partition from an image file. |
| **Firmware upgrade** | Flash a scatter firmware folder with its preloader and DA. |
| **Erase** | Format a named partition. |
| **GSI installation** | Eleven-step system image install with vbmeta and empty-partition handling. |
| **Root** | Flash a patched boot image, alone or as an automated four-step sequence. |
| **Verity** | Disable verity and verification with a vbmeta image. |
| **Slots** | Set the active A/B slot and read it back. |
| **Transsion debloat** | Remove 80 listed packages for user 0, in a safe set or all-in-one, with restore. |
| **Logs** | Two screenshots and a full text log saved after every operation. |
| **Appearance** | Theme, font, size and background image for the console window. |

## Screenshots

<p align="center">
  <img src="docs/gsi-menu.png" alt="GSI Flash Utility menu with device detection, bootloader, GSI, root, vbmeta and slot options" width="900" />
</p>

The GSI utility is one screen of the main menu. Device detection prints both
`fastboot devices` and `adb devices` and records the result in the operation log.

## Download

| Artifact | Size | SHA-256 |
| --- | --- | --- |
| [`GSI-Flash-Tool-v2.1-windows-x64.zip`](https://github.com/Shelby746/GSI-Flash-Tool-v2.1/releases/download/v2.1/GSI-Flash-Tool-v2.1-windows-x64.zip) | 54.4 MB | `adce323c3ce45c7e933938dd1d66727934fe2a46904a76000ed8fbc199dcd57d` |

The archive contains the application folder, the Download Agent library, the
driver installers and `GSI/empty_partition.img`. Extract it anywhere; nothing is
installed outside that folder.

### Verify a download

```powershell
Get-FileHash .\GSI-Flash-Tool-v2.1-windows-x64.zip -Algorithm SHA256
```

## Requirements

| Requirement | Notes |
| --- | --- |
| Windows | Windows 10 or Windows 11, 64-bit |
| Runtime | `cmd.exe` and Windows PowerShell 5.1, both present by default |
| Drivers | MediaTek VCOM and Transsion BROM drivers; installers are in `Flash_tool_V2.1_Drivers\` |
| Cable | A USB data cable; charge-only cables do not enumerate |
| MediaTek target | Needed only for the DA-based partition and firmware options |
| Android target | USB debugging on for ADB, bootloader or Fastbootd for GSI and root work |

The driver installers request elevation. The menu itself does not need
administrator rights for ADB and Fastboot operations.

## Quick start

1. Extract the archive so the folders sit side by side.
2. Run `Flash Tool V2.1\flash_tool_V2_1.bat`.
3. Check the header line: `antumbra [OK]  adb [OK]  fastboot [OK]`. A missing
   component shows `[NO]` and the matching menu options stop with a message
   instead of running.
4. Pick an option and follow the prompts. Every file is chosen through a Windows
   file dialog; nothing is typed as a path unless the operation asks for a
   partition name.
5. For DA operations, select the Download Agent first. The matching file is in
   `Flash_tool_Da_(Download agents)\`, named after the chipset.
6. An auth file (`*.auth`) is optional and only needed on protected chipsets.

## Menu map

| Option | Action | Command behind it |
| --- | --- | --- |
| 1 | Check partitions | `antumbra pgpt` |
| 2 | Read all partitions (backup) | `antumbra read-all --skip userdata` |
| 3 | Read partition (single) | `antumbra read <name> <out.bin>` |
| 4 | Write partition (single) | `antumbra write <name> <file>` |
| 5 | Firmware upgrade | `antumbra scatter <folder> -p <preloader>` |
| 6 | Erase partition | `antumbra format <name>` |
| 7 | Reboot | `antumbra reboot` |
| 8 | GSI Flash Utility | Fastboot and ADB flows, see below |
| 9 | Transsion Debloat | `adb shell pm uninstall`, `pm install-existing` |
| 10 | Logs / screenshots | Log folder, last log, ask-each-time toggle |
| 11 | Appearance | Theme, font, background image |
| 0 | Exit | Removes its temporary package lists |

Every DA option accepts an optional `-a <auth>` argument, added when an auth
file is selected.

## GSI installation

The install is a fixed eleven-step sequence. Steps 1 and 2 are skipped when the
device is already in Fastboot.

| Step | Action |
| --- | --- |
| 1 | `adb devices` and wait for authorisation |
| 2 | `adb reboot bootloader` |
| 3 | `fastboot flash --disable-verity --disable-verification vbmeta` |
| 4 | `fastboot reboot fastboot` and wait for Fastbootd |
| 5 | `fastboot erase system` |
| 6 | `fastboot flash product empty_partition.img` |
| 7 | `fastboot flash system_ext empty_partition.img` |
| 8 | `fastboot flash system <GSI image>` |
| 9 | `fastboot reboot recovery` |
| 10 | On the phone: wipe data / factory reset |
| 11 | On the phone: reboot system now |

The tool stops at the first failing step and names it. It does not continue with
the remaining writes.

You need three files: a `vbmeta.img` for the device, `empty_partition.img` from
`GSI/`, and the GSI system image itself. The empty image frees `product` and
`system_ext` so a GSI fits on devices with a small `super` partition.

## Root, verity and slots

| Menu entry | What happens |
| --- | --- |
| Root image installation | `fastboot flash boot <patched image>` |
| Disable verity / verification | `fastboot reboot fastboot`, then `fastboot --disable-verity --disable-verification flash vbmeta <image>` |
| Automated root deployment | Reboots to the bootloader by ADB or Fastboot, flashes `boot`, flashes stock `vbmeta` with verity disabled, reboots |
| Active slot selection | `fastboot --set-active=a` or `b`, optional `getvar current-slot`, then reboot |

The automated sequence asks you to confirm that the bootloader is unlocked
before it starts, and diverts to the unlock menu if it is not.

## Transsion debloat

The list is compiled into the menu script: 8 categories, 55 packages in the safe
set and 80 in the all-in-one set. The count shown on screen is read from the
connected phone, so it reflects what is actually installed.

| Mode | Behaviour |
| --- | --- |
| Safe remove | Removes the 55 safe packages: ads, promo, recommendation, telemetry, app stores, updaters, assistants, wallpapers, Google and Facebook extras |
| All-in-one remove | Removes all 80, including the keyboard, file manager, browser, Phone Master, cloud, weather, Google app and Photos |
| Restore | Brings every listed package back for user 0 |

Removal uses `adb shell pm uninstall -k --user 0`, so app data stays on the
device and the package can be restored with
`adb shell cmd package install-existing --user 0`. The all-in-one set removes
apps some features depend on; keep replacements ready before running it.

## Logs and screenshots

After each operation the tool writes three files to the log folder:

| File | Contents |
| --- | --- |
| `<date>_<time>_<operation>_1_flashing_done.png` | The console as it looked when the operation finished |
| `<date>_<time>_<operation>_2_flashing_time.png` | The duration summary |
| `<date>_<time>_<operation>_screen_log.txt` | The whole screen as plain text |

The default folder is `flash_logs\` beside the script. It can be changed, reset,
or set to ask every time. The screenshots are rendered from the console buffer
through PowerShell and System.Drawing; no screen capture tool is needed.

## Appearance

Theme, font, size, background image and background opacity are stored in
`flash_tool_settings.ini` and reloaded at start. Option 5 registers a Windows
Terminal profile with the chosen background and reopens the tool inside it; that
writes a fragment to
`%LOCALAPPDATA%\Microsoft\Windows Terminal\Fragments\FlashTool\flashtool.json`.

Windows Terminal ignores the console font API, so the font entry applies to the
classic console host only. The script says so when the call fails.

## Repository layout

| Path | Contents |
| --- | --- |
| `Flash Tool V2.1\flash_tool_V2_1.bat` | Menu, PowerShell blocks and the debloat package list |
| `Flash Tool V2.1\antumbra.exe` | MediaTek CLI and TUI backend, 2.0.0 |
| `Flash Tool V2.1\adb.exe`, `fastboot.exe` | Android platform-tools 37.0.1 with `AdbWinApi.dll` and `AdbWinUsbApi.dll` |
| `Flash Tool V2.1\` other files | `etc1tool`, `mke2fs`, `make_f2fs`, `sqlite3`, `hprof-conv`, `NOTICE.txt`, `Magisk.apk` |
| `Flash_tool_Da_(Download agents)\` | 15 Download Agent files for MT6765 through MT6983 and `DA_BR_X6871.bin` |
| `Flash_tool_V2.1_Drivers\` | MediaTek and Transsion driver installers and batch launchers |
| `GSI\empty_partition.img` | Blank image used by the GSI `product` and `system_ext` steps |
| `docs\` | Screenshots used in this README |

## How it works

Three layers, no hidden service:

1. **The menu** is a batch script. It handles input, file dialogs, confirmations,
   timing and logs, and calls PowerShell only for dialogs, font changes and the
   screenshot renderer.
2. **MediaTek operations** are one `antumbra` command per action. The tool
   selects the DA, passes the optional auth file, and reports the exit code.
3. **Android operations** are plain `adb` and `fastboot` commands, with waits for
   the bootloader and for Fastbootd between steps.

The Download Agent is the only chipset-specific file. A DA that does not match
the SoC fails at the first handshake.

## Troubleshooting

### The header shows `antumbra [NO]` or `fastboot [NO]`

Start the script from its own folder. It runs `where` against the current
directory, so the three bundled executables must sit beside the `.bat`.

### The phone is not detected in Fastboot

`fastboot devices` prints nothing until the target is in the bootloader or
Fastbootd. For GSI work, enable USB debugging first and let the tool reboot it.
For a manual start, use the device's own key combination.

### ADB stays `unauthorized`

Unlock the phone, accept the USB debugging prompt, and set the USB mode to file
transfer rather than charge only. Revoking USB debugging authorisations and
reconnecting forces a fresh prompt.

### The DA or auth file is rejected

The DA, auth file, scatter and preloader must all match the chipset. Use the
vendor firmware package for the exact model rather than a file from another
device. The device's own error text appears in the console and in the log.

### The GSI install stops at step 5 or 8

`erase system` and `flash system` need Fastbootd and enough space in `super`.
Confirm the target reached Fastbootd, and use the supplied `empty_partition.img`
for `product` and `system_ext` before writing the system image. A GSI built for
a different Android version or ABI will flash and then fail to boot.

### Windows warns about the folder or the executables

Nothing here is code-signed. SmartScreen and some antivirus products flag
unsigned batch files that call `adb` and `fastboot`. Verify the ZIP hash and
check the script before running it.

### The screenshots show the wrong font

The font call applies to the classic console host. Windows Terminal keeps its
own profile font; change it in the terminal settings.

## FAQ

<details>
<summary>Is the source code included?</summary>

The menu script is included and readable; it is the application. `antumbra.exe`
is a bundled third-party CLI and its source is not part of this repository. The
platform-tools binaries are Google's, under Apache-2.0, with `NOTICE.txt`
alongside them.
</details>

<details>
<summary>Does the PC need root or an unlocked bootloader?</summary>

No. Root and bootloader unlock apply to the target phone. The PC only needs the
USB drivers and permission to open the device.
</details>

<details>
<summary>Does debloat delete app data?</summary>

No. Packages are removed for user 0 with `-k`, which keeps data. Restore
reinstalls them. Removing the keyboard or launcher before installing a
replacement leaves the phone awkward to use until a restore.
</details>

<details>
<summary>Does a GSI install wipe the phone?</summary>

Yes. It erases `system`, rewrites `product` and `system_ext`, and requires a
factory reset on the phone before the first boot.
</details>

<details>
<summary>Which chipsets are covered?</summary>

The DA folder covers MT6765, MT6768, MT6789, MT6833, MT6855, MT6877, MT6878,
MT6893, MT6895, MT6897 and MT6983, plus `DA_BR_X6871.bin` for the Infinix X6871.
Other chipsets need their own DA file, selected manually.
</details>

<details>
<summary>Can it run on Linux or on ARM Windows?</summary>

No. The menu is a batch script and every binary in the folder is a Windows x64
executable. The Linux build is a separate application, linked below.
</details>

<details>
<summary>Does it phone home?</summary>

The script makes no network calls. `antumbra` and the platform-tools binaries are
local CLI programs; the menu passes them a DA path and a file, nothing else.
</details>

## Warning

- Flashing or erasing the wrong partition can brick the device.
- A GSI install erases `system` and requires a factory reset.
- Bootloader unlock and relock both wipe user data.
- The all-in-one debloat list removes apps that some phone features depend on.
- Keep the stock firmware and a partition backup before writing anything, and do
  not unplug the cable during a flash.

## Related builds

| Build | Platform | Where |
| --- | --- | --- |
| Shelby Recovery Tool 2.2 | Windows x64 | [Python and PySide6 desktop application](https://github.com/Shelby746/Shelby_Recovery_Tool_V2.2_Source) |
| Shelby Recovery Tool 2.0 | Android | [Trial APK](https://github.com/Shelby746/shelby-recovery-tool-android) |
| Shelby Recovery ADB Tool 1.9 | Android | [Source and signed APKs](https://github.com/Shelby746/Shelby-Recovery-ADB-Tool-v1.9-Android-ADB-Fastboot-Utility-Full-Source-Code) |
| Shelby Recovery Tool 1.0.0 | Linux x64 | [Electron bundle](https://github.com/Shelby746/shelby-recovery-tool-linux-version) |
| Shelby Recovery Tool 1.0.0 | Windows x64 | [Initial portable release](https://github.com/Shelby746/Shelby-Recovery-Tool-v1.0.0-Full-Portable-Edition-Initial-Release) |
| SHELBY VIBECODER 02 | Windows x64 | [Desktop agent console](https://github.com/Shelby746/Shelby-VibeCode-21) |

## Credits

- Menu, workflow and packaging: Thomus Shelby.
- MediaTek backend: antumbra CLI 2.0.0, bundled binary.
- ADB and Fastboot: Android platform-tools 37.0.1, Google, Apache-2.0.
- Magisk: topjohnwu, GPL-3.0. The APK is included in the application folder.
- Driver packages: MediaTek and Transsion vendor installers.

## License

MIT for the menu script, documentation and repository content. See
[LICENSE](LICENSE). Bundled components keep their own licenses: platform-tools
under Apache-2.0 with `NOTICE.txt`, Magisk under GPL-3.0, and the vendor driver
installers under their vendor terms.
