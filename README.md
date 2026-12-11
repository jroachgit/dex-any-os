# DeX Any OS

Run Samsung DeX in a window on Windows, macOS, or Linux. Samsung dropped support for the much-loved native **DeX for PC** app on Galaxy devices running One UI 7 and later. These launchers use [scrcpy](https://github.com/Genymobile/scrcpy) to create a virtual external monitor on your Galaxy device, emulating an attached display. The phone runs DeX on that display and scrcpy streams it to your computer, where you can control it with your keyboard and mouse. [Samsung’s DeX for PC support notice](https://www.samsung.com/au/support/apps-services/changes-connecting-mobile-devices-to-pc/)

> [!TIP]
> **Tap the mouse-release key to get your pointer back.** The default is **Right Alt** on Windows and Linux and **Left Control** on macOS. Press and release the key by itself, then click another window to move keyboard focus. Click inside scrcpy to capture the mouse again. To choose another key, open **S → K** in the launcher. [scrcpy mouse capture](https://github.com/Genymobile/scrcpy/blob/master/doc/mouse.md#physical-mouse-simulation)

## Getting started

1. Use a Galaxy device that supports DeX on an external display. Whether DeX opens on a virtual display depends on your device and One UI version.
2. On your phone, enable **Developer options** and **USB debugging**. Connect it with a USB data cable, unlock the phone, and accept the USB debugging prompt.
3. Follow the instructions for your operating system, then choose a display preset.

### Windows

On Windows 10 or 11, download [`Dex_launch.bat`](Dex_launch.bat) and double-click it. The launcher uses an existing scrcpy copy or installs it through WinGet when needed. WinGet adds scrcpy to your user PATH, and the launcher refreshes its PATH so it can continue in the same window.

If WinGet is unavailable, install [Microsoft App Installer](https://apps.microsoft.com/detail/9nblggh4nns1), or download the [official Windows scrcpy ZIP](https://github.com/Genymobile/scrcpy/releases/latest) and extract its contents so that `scrcpy\scrcpy.exe` sits beside the batch file. Keep the other files from the ZIP alongside `scrcpy.exe`. Use a current release, such as scrcpy 5.0.1, because the launcher uses the `--keep-active` option. [scrcpy Windows installation guide](https://github.com/Genymobile/scrcpy/blob/master/doc/windows.md)

When scrcpy is found on PATH, the launcher quietly checks the WinGet catalog once per session. If WinGet finds an update, the launcher prints a short notice and continues. To install the update, run `winget upgrade --id Genymobile.scrcpy --exact --source winget`. For a portable copy beside the launcher, download and extract a newer ZIP when you want to update it.

### macOS

Install scrcpy and Android Debug Bridge (ADB) with Homebrew. Skip the ADB command if `adb` is already on PATH. [scrcpy macOS installation guide](https://github.com/Genymobile/scrcpy/blob/master/doc/macos.md)

```bash
brew install scrcpy
brew install --cask android-platform-tools
```

Download [`Dex_launch.sh`](Dex_launch.sh), open Terminal, and change to the folder containing the script. For example, if you saved it in Downloads, run these commands.

```bash
cd ~/Downloads
bash Dex_launch.sh
```

### Linux

Install a current scrcpy release and make sure `scrcpy` and `adb` are available on PATH. Some distribution packages are too old for the flags the launcher uses. If needed, use Genymobile’s official release for your architecture or follow its installation guide. [scrcpy Linux installation guide](https://github.com/Genymobile/scrcpy/blob/master/doc/linux.md)

Download [`Dex_launch.sh`](Dex_launch.sh) and run it from a terminal in the download folder.

```bash
bash Dex_launch.sh
```

On macOS and Linux you can also extract an official scrcpy archive into a folder named `scrcpy` beside the launcher, with the executable at `scrcpy/scrcpy`. Keep the other archive files alongside it. Update scrcpy using the same installation method.

## Display presets

| Key | Mode | Resolution | Density |
| --- | --- | --- | --- |
| 1 | DeX Full HD | 1920 × 1080 | 200 DPI |
| 2 | DeX Full HD, compact | 1920 × 1080 | 160 DPI |
| 3 | DeX 16:10 | 1920 × 1200 | 200 DPI |
| 4 | DeX 16:10, compact | 1920 × 1200 | 160 DPI |
| 5 | Virtual display with system UI hidden | 1920 × 1080 | 200 DPI |
| 6 | Virtual display with system UI hidden | 1920 × 1200 | 200 DPI |
| 7 | Mirror the phone screen | Phone’s native display | Phone’s density |
| 8 | DeX QHD (1440p, often called 2K) | 2560 × 1440 | 240 DPI |
| 9 | DeX 4K UHD | 3840 × 2160 | 320 DPI |
| A | DeX 4:3 at 1080 pixels high | 1440 × 1080 | 200 DPI |

## Settings and controls

Press **S** on the main menu to change the default preset, startup timeout, or mouse-release key. The initial preset is **2** after **3 seconds**. Set the timeout to **0** to wait indefinitely. **Restore defaults** resets all three settings.

| OS | Settings file |
| --- | --- |
| Windows | `%LOCALAPPDATA%\DeXonWindows\settings.txt` |
| macOS | `~/Library/Application Support/DeXAnyOS/settings.txt` |
| Linux | `~/.config/dex-any-os/settings.txt` or `$XDG_CONFIG_HOME/dex-any-os/settings.txt` |

After scrcpy closes, you can retry the same mode, return to the menu, or exit.

### Keyboard shortcuts

- **Send shortcuts to Android.** When scrcpy has keyboard focus, typing and app shortcuts such as **Ctrl+C**, **Ctrl+V**, and **Ctrl+Z** reach the active Android app. If you assign one Ctrl key to scrcpy, use the other Ctrl key for these shortcuts. Your desktop can intercept system shortcuts such as **Alt+Tab** or **Command+Tab**. [scrcpy keyboard shortcuts](https://github.com/Genymobile/scrcpy/blob/master/doc/shortcuts.md)
- **Control scrcpy.** The mouse-release key is also the scrcpy shortcut modifier. Hold your chosen key and press **F** for fullscreen, **S** for the Android app switcher, or **K** for Android’s physical keyboard settings. Choose left or right **Ctrl**, **Alt** (Option on Mac), or **Super** (Windows or Command). [scrcpy keyboard shortcuts](https://github.com/Genymobile/scrcpy/blob/master/doc/shortcuts.md)

## Troubleshooting

- If scrcpy cannot find the phone, unlock it, reconnect the data cable, and check for the USB debugging prompt.
- If 4K fails or feels slow, try QHD or Full HD. High resolutions depend on the phone’s video encoder.
- If the virtual display opens with ordinary Android UI, your device or One UI version may handle virtual displays differently. Use **7** to check that ordinary screen mirroring works. Modes **5** and **6** hide the virtual display’s launcher and navigation UI and may appear blank until an app opens on that display. [scrcpy virtual display options](https://github.com/Genymobile/scrcpy/blob/master/doc/virtual-display.md)

## Contributing

Contributions are welcome, including documentation fixes, new display presets, and reports from other Galaxy devices.

- If something goes wrong, include your Galaxy model, One UI version, computer OS and version, scrcpy version, the preset you selected, and any error shown in the launcher. [Open an issue](https://github.com/jroachgit/dex-any-os/issues/new)
- If you have a fix or improvement, describe what changed and how you tested it. [Open a pull request](https://github.com/jroachgit/dex-any-os/compare)

## Licence and credits

The launcher and its documentation are released under the MIT License. [Full licence text](LICENSE)

DeX Any OS uses scrcpy, developed by Genymobile and its contributors and released under the Apache License 2.0. [scrcpy project](https://github.com/Genymobile/scrcpy) · [scrcpy licence](https://github.com/Genymobile/scrcpy/blob/master/LICENSE)
