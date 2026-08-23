# FL Studio on Linux

This project provides a shell-based installer and launcher for running FL Studio on Linux through Wine.

This setup is intended for the current FL Studio 2026 release line, with fallbacks for the FL Studio 2025 and 21 release lines.

## What it does

- Downloads the FL Studio installer from Image-Line.
- Sets up a Wine prefix in `~/.local/share/fl-studio/prefix`.
- Installs Winetricks components (`corefonts`, `cjkfonts`, `dotnet48`, `vcrun2022`).
- Downloads `msgothic.ttc` from the Microsoft-Fonts GitHub repository and copies it into the Wine prefix.
- Installs a launcher command named `fl-studio`.

## Files

- `fls-installer.sh`: installer script.
- `fl-studio`: launcher script.
- `README.md`: this document.
- `images/activation.png`: activation screenshot.

## Requirements

Recommended packages:

- Wine Staging.
- `wget`.
- `pv`.
- `winetricks`.
- `find`, `ln`, `chmod`, and `readlink` from standard system tools.
- An audio backend such as ALSA, PipeWire, or JACK.

On Arch-based systems, a common install command is:

```bash
sudo pacman -S wine-staging wget pv winetricks
```

For audio support, make sure at least one of ALSA, PipeWire, or JACK is installed and available on your system.

## Installation

Clone the repository:

```bash
git clone https://github.com/XionBlueraven/fl-linux
cd fl-linux
```

Make the installer executable:

```bash
chmod +x fls-installer.sh
```

Then run it:

```bash
./fls-installer.sh
```

You can also pass a local installer path if you already downloaded FL Studio manually.

## Installed layout

After installation, the standardized layout is:

```text
~/.local/share/fl-studio/
├── fl-studio
├── downloads/
└── prefix/

~/.config/fl-studio-rc
~/.local/bin/fl-studio
```

The launcher script is stored in the app folder, marked executable, and symlinked into `~/.local/bin`, so the command can be run as `fl-studio` if `~/.local/bin` is in `PATH`.

## Launcher behavior

Start FL Studio with:

```bash
fl-studio
```

If `~/.local/bin` is not in your shell `PATH`, run it directly with:

```bash
~/.local/share/fl-studio/fl-studio
```

The launcher reads the config from `~/.config/fl-studio-rc`, checks the Wine prefix for FL Studio, and starts the stable install path first.
If that exact path is not found, it falls back to the first matching `FL64.exe` or `FL.exe` it can find.

## Activation

After installation, FL Studio can be activated with your Image-Line account using **Unlock with account**. The screenshot below shows the account-based unlock option in the FL Studio trial window.

![Activation screen](images/activation.png)

Use the account-based unlock flow instead of `Unlock on web` when you want to sign in and activate FL Studio inside the app.

## Uninstall

To remove the app using the installer:

```bash
./fls-installer.sh uninstall
```

That removes the FL Studio app folder, config file, and launcher symlink created by the installer.

## Notes

- This is a community-style Linux setup, not an official Image-Line project.
- The `msgothic.ttc` font is fetched from GitHub because it is useful for compatibility with some FL Studio setups.
- Web-based areas such as FL Cloud, Gopher, and the Sounds tab may still appear blank white or black under Wine Staging due to WebView2-related limitations.