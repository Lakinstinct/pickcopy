# PickCopy

A small, free, lightweight Windows 10/11 app for photo studios. It copies the original photos your client picked: pick the originals folder and the client's selected-photo folder (or a list of names), preview what matches, then copy to an output folder.

Inspired by Sanjay Kumar Swami's Studio Helper Software.

- Preview with matched / missing / conflict counts, progress, Stop and a local log
- Ignore-case matching and RAW / JPG filters
- English and Tamil
- Local-only logging; crash reporting, update check and licence gate are off by default

Built with Go and Wails v3 (`wails-ui/`). Windows builds and tests run in GitHub Actions.

License: GPL-3.0 (see LICENSE).
