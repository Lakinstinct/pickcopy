# PickCopy

A small, free, lightweight Windows 10/11 app for photo studios. It copies the original photos your client picked.

Inspired by Sanjay Kumar Swami's Studio Helper Software.

![PickCopy preview](docs/screenshots/preview.png)

## What it does

1. Choose the **Originals folder** (all your photos).
2. Choose the **Client Selection** (the folder of picked photos, a pasted list of names, or a list file).
3. Choose the **Copy To folder**.
4. Click **Preview**: you see how many names matched, how many were not found, and how many files will be renamed. Nothing is copied yet.
5. Click **Copy files**. Progress, time left and a **Stop** button are shown.

Names are matched by file name, extension ignored. Sub-folders are searched.

## Features

- Preview with Matched / Not found / Renamed counts, and a **View lists** dialog
- Save the not-found list to a file
- Ignore case, RAW only / JPG only filters, keep sub-folders, dated copy folder
- Optional size and checksum verification after copy
- Guided tour and Help section with topic pages
- English and Tamil
- Local log files, export logs from Help
- No installer password. Crash reporting, update check and licence gate are off by default and send nothing until enabled

## Install

Download the setup file from the Windows build artifact (Actions, "PickCopy v4 Windows check"), run it and follow the wizard: Next, Install, Finish. The app starts with an optional Welcome page (log folder and default folders). You can skip it and change everything later in Settings.

![Welcome page](docs/screenshots/welcome.png)

Tamil interface (Settings, Language):

![Tamil settings](docs/screenshots/tamil-settings.png)

## Build from source

Go and Wails v3 (`wails-ui/`). The Windows installer script is NSIS (`wails-ui/installer/project.nsi`).

```
cd wails-ui
go test ./core/... ./cmd/pickcopy
go build -trimpath -ldflags "-H windowsgui -s -w" -o bin/PickCopy.exe ./cmd/pickcopy
```

Windows builds, tests and the screen recording run in GitHub Actions (manual dispatch).

## Milestone status (Dec 7, 2026, branch v1.01-final, not final)

Version scheme: app 1.01, exe file version 1.1.0.0. Installer: default NSIS only.

Proven (CI run 47261085086 on Windows Server 2022, frames and logs viewed):
- Install with the setup wizard, Desktop and Start Menu shortcuts with the icon.
- First-launch Welcome, guided tour, Settings with Application Log, Help, About.
- 35 client names against 30 originals (35 real Pexels photos, 5 random originals deleted): Preview 30 matched, 5 not found, Copy 30 copied, 30/30 byte-identical, none of the 5 missing names created.
- Alt keyboard shortcuts for Preview, Copy, Settings, Help, About, Exit.
- Log header shows "PickCopy 1.01 (build 1.1.0.0)".

Not proven:
- The copied photos as real pictures on camera (the CI runner draws only generic icons in Explorer).
- The Add/Remove Programs icon pixels (registry value checked, pixel not read).
- The About and Exit scenes in frames of the latest run.
- Tamil translation is parked, not tested.
- No release. Main branch not updated; merge only on the owner's word.

## Status

Version 1.01, test build. Checked on a Windows runner: installer, first launch, folder pickers, preview, copy, tour. See Milestone status above. Not yet checked on a real studio PC.

## License

GPL-3.0, see [LICENSE](LICENSE).
