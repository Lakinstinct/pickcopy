# ModernLDS: a themed NSIS installer for Windows apps

A dark, modern installer and uninstaller UI for NSIS (Wails-style `wails_tools.nsh` projects). The theme changes how the wizard looks and flows. It never changes what gets installed: sections, files, shortcuts and uninstall logic stay in your own `.nsi`.

| Welcome | Install folder |
|---|---|
| ![welcome](docs/screenshots/theme-1-welcome.png) | ![dir](docs/screenshots/theme-2-dir.png) |
| **Finished** | **Uninstall** |
| ![finish](docs/screenshots/theme-5-finish.png) | ![uninstall](docs/screenshots/theme-7-un-confirm.png) |

(Screenshots are from a CI run on a Windows runner. See "What is tested".)

## Adopt it in your app

1. Copy these into your installer folder: `theme/` (with `assets/`), `modern.nsi`, `build-installer.ps1`, `app.json`.
2. Edit `app.json` once:
   - `AppName`, `AppExe`, `Company`, `Copyright`, `Version`, `Version4` (strict `a.b.c.d`)
   - `InstallScope`: `user` (no admin prompt, default) or `admin`
   - `Brand` (header text), `Tagline`, up to three `Chips`, optional `Credit`. An empty value is left out of the wizard.
3. Build:

       pwsh build-installer.ps1 -ExePath ..\bin\YourApp.exe -ExtraDefine "ARG_WAILS_AMD64_BINARY=..\bin\YourApp.exe"

   When `-ExePath` is given, name, version, company, copyright (and the icon, if no `icon.ico` is present) are read from the exe's Windows version info, so nothing is typed twice. Add `-NoFromExe` to use `app.json` instead. A mismatch is printed as a warning.
4. No `.nsi` editing is needed. `modern.nsi` only has fallback defaults.

## How the values flow

`app.json` and the exe's version info go into `build-installer.ps1`, which passes them to `makensis` as `/D` defines (`LDS_APP_NAME`, `LDS_APP_EXE`, `LDS_APP_TAGLINE`, `LDS_BRAND`, `LDS_CHIP1..3`, `LDS_APP_CREDIT`, `INFO_*`). Colours can be set the same way (`LDS_COL_BG`, `LDS_COL_FG`, `LDS_COL_MUTED`, `LDS_COL_BLUE`, as `0x00RRGGBB`).

## Behaviour

- Per-user install by default to `%LOCALAPPDATA%\Programs\<AppName>`. The manifest requests `asInvoker`.
- Uninstall removes only the files the installer put there. It never removes `$INSTDIR` recursively. The "also remove my settings and logs" box is off by default.
- The compile fails if the product name is empty or contains a backslash or `..`, because the uninstaller removes per-app folders named after it.
- No network calls in the theme. The only download is the Microsoft WebView2 bootstrapper from the Wails macro, and only when WebView2 is missing.
- No tracking, no telemetry, no tokens.

## Rebranding the artwork

Buttons and the header brandmark are bitmaps in `theme/assets/`, baked at 2x. Regenerate them with `python3 theme/gen_assets.py` (needs Pillow and the Inter font at `/tmp/inter.ttf`). `--mock --app-name ... --tagline ...` renders page previews. The header text is drawn at run time from `Brand`, so a rebrand needs no regenerated assets.

## What is tested

A GitHub Actions job on a Windows runner builds the installer, then drives it with real clicks and screenshots: welcome, customize, back, install, finish, launch-on-finish, uninstall, settings kept. It also asserts that no control is clipped, that the installer's version, company and copyright equal the exe's, and that the manifest is `asInvoker`.

Not tested: upgrade over an older install, install paths with spaces, all-users scope, high-DPI scaling, real (non-CI) machines, code signing.

## Licence

None is set in this folder. The owner picks one before release.
