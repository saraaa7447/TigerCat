# TigerCat

<img width="214" height="75" alt="tigercat" src="https://github.com/user-attachments/assets/9efa2dfa-425c-4bd2-bdc4-84e6f3d420a6" />

An unofficial native port of [RunCat Neo](https://github.com/runcat-dev/RunCatNeo)
for **Mac OS X 10.4 Tiger and later**.

A cat (or one of seven other runners) runs in your menu bar. The busier
your CPU, the faster it runs.

This port is a rewrite in Objective-C 1.0 and AppKit. It uses only APIs that exist on
Tiger and looks up anything newer at run time.

## Features

| RunCat Neo                          | TigerCat                                              |
| ----------------------------------- | --------------------------------------------------------- |
| 8 built-in runners                  | Same 8 runners, same artwork and frame orders             |
| Speed follows CPU usage (1x to 20x) | Same formula (`RunnerService.updateRunnerSpeed`)          |
| "Slow down under load"              | Yes                                                       |
| "Flip horizontally"                 | Yes (drawn with AppKit, since Core Image filters are 10.5+) |
| Update interval 3 / 5 / 10 s        | Yes                                                       |
| Launch at login                     | Yes: loginwindow prefs (10.4), LSSharedFileList (10.5 to 12), SMAppService (13+) |
| Dashboard with CPU / memory         | CPU and memory usage at the top of the menu               |
| Custom runners                      | PNG folders (see below)                                   |
| Open Activity Monitor, About, Quit  | Yes                                                       |
| 10 languages                        | Same 10, generated from Neo's string catalogs             |
| -                                   | Optional CPU percentage next to the runner                |

Everything lives in the status item's menu, so there is no settings window.

These Neo features are not ported: the metrics bar, custom metrics (JSON
sources), the Runner Gallery downloader, donations, onboarding, and the
custom-runner editor.

## Download
Go to the releases tab or click [here](https://github.com/saraaa7447/TigerCat/releases/)

## Building

### On Tiger or Leopard (PowerPC + Intel)

You need Xcode 2.5 on Tiger, or Xcode 3.x on Leopard, with the
**Mac OS X 10.4 Universal SDK** installed.

```sh
cd TigerCat
make            # same as "make legacy" when /Developer/SDKs/MacOSX10.4u.sdk exists
open "build/TigerCat.app"
```

The result is a `ppc` + `i386` binary for Mac OS X 10.4 through macOS 10.14.
PowerPC Macs run it natively. Intel Macs on 10.4 to 10.14 run the i386
slice. macOS 10.15 and later removed 32-bit support, so use the modern build
there.

### On a current Mac (Intel + Apple Silicon)

```sh
cd TigerCat
make modern
open "build/TigerCat.app"
```

This makes an ad-hoc-signed `x86_64` + `arm64` binary for macOS 10.13 and later.

Both builds come from the same sources.

## Custom runners

Choose **Runner ▸ Open Custom Runners Folder…** to open
`~/Library/Application Support/TigerCat/Runners/`. Put one folder per
runner in it:

```
Runners/
  My Bird/
    frame-0.png
    frame-1.png
    ...
```

- Frames play in file-name order, compared numerically, so `frame-10`
  comes after `frame-9`.
- Frames can sit directly in the folder or in a `frames/` subfolder. That
  means an unzipped RunCat Neo / Runner Gallery archive works as it is.
- Any height works. Frames are scaled to 18 pt, so 36 px tall art is sharp
  on Retina screens.
- Runners are drawn as monochrome templates. To keep the colors, add a
  `metadata.json` containing `"type": "color"`, as Runner Gallery archives do.

Then choose **Runner ▸ Reload Custom Runners**.

## License
Apache 2.0
TigerCat is derived from RunCat Neo, Copyright 2026 Kyome22 (Takuto
Nakamura). The runner artwork and translations come from RunCat Neo, while the
app icon is custom for TigerCat, made by me. All source files were rewritten for this port
and are marked as derived works.
TigerCat is not affiliated with or endorsed by the RunCat Neo authors.
