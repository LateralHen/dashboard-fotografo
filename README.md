# Dashboard del fotografo

*[Leggi in italiano](README.it.md)*

Every photo carries the aperture, shutter speed, ISO and focal length you took it with. This desktop app reads them from a whole folder and shows you how you shoot: which focal lengths you really use on a zoom, how far you push the ISO, how often you shoot wide open.

The name means "the photographer's dashboard". The interface is in Italian only, for now.

![ISO values used with a zoom, as a histogram and as a radar chart](docs/iso.png)

*The photos in these screenshots are made up.*

In the menu on the left you choose which photos to look at: all of them, those from one camera, those from one lens, or one lens on one specific camera. At the top you choose what to measure.

Aperture, shutter speed and ISO can be read in full, half or third stops. Focal length can be the one written on the lens or the full-frame equivalent, which helps when comparing cameras with different sensors.

The cross-data view looks at values in pairs. Focal length and shutter speed together, for example, tell you whether you are shooting too slow at 200 mm.

![Four heatmaps crossing focal length, aperture, ISO and shutter speed](docs/incroci.png)

Bars, dots and cells are clickable: they open the list of photos behind that number, with name and folder, so you can find them again.

There is no chart of how many photos you take per month. That depends on how much free time you have, not on how you shoot.

## Other people's photos

If the folder also contains a friend's photos, they would skew the results. So on first launch the app groups photos by camera and by signature, meaning the author name saved in the photo, and asks you which ones to count. If a new camera or signature shows up later, it asks again.

If you lent someone your camera without changing the signature, though, those photos look like yours and the app has no way to tell.

## Download

On Linux (x86-64), download [dashboard-fotografo-linux.tar.gz](https://github.com/LateralHen/dashboard-fotografo/releases/latest/download/dashboard-fotografo-linux.tar.gz), extract it and run `./installa.sh`: the app appears in your applications menu. `./installa.sh togli` removes it. If you'd rather not install anything, you can open `dashboard_fotografo` directly from the same folder.

On Windows, download [dashboard-fotografo-windows.zip](https://github.com/LateralHen/dashboard-fotografo/releases/latest/download/dashboard-fotografo-windows.zip), extract the whole folder and open `Dashboard del fotografo.exe`. The app is not signed, so Windows may warn you that it doesn't recognize it: choose "More info" and then "Run anyway".

Earlier versions are on the [releases page](https://github.com/LateralHen/dashboard-fotografo/releases). I use it on Fedora; the Windows build is compiled and launched automatically on GitHub, but I haven't used it on a real PC yet.

### On a Mac

There is no file to download, because I don't have a Mac to build and test it on. The code is the same, though, and you can build it yourself. You need [Flutter](https://docs.flutter.dev/platform-integration/macos/setup) 3.50 or later and Xcode:

```sh
git clone https://github.com/LateralHen/dashboard-fotografo.git
cd dashboard-fotografo
flutter build macos --release
open build/macos/Build/Products/Release
```

This opens the folder with the app: drag it into Applications. If something goes wrong, [let me know](https://github.com/LateralHen/dashboard-fotografo/issues).

## What it reads

I have tested it with Canon photos in CR3, CR2 and JPG. The reader also covers NEF, ARW, DNG, RAF, ORF, RW2 and PEF, but I have no files from those brands to check it with. If you use Nikon, Sony, Fujifilm or anything else and something looks off, [open an issue](https://github.com/LateralHen/dashboard-fotografo/issues) and tell me your camera and lens.

HEIC files from phones are not supported. If you have both the RAW and the JPG of a shot, it counts once. When a photo is missing a value, it is left out only of the chart for that value.

Photos are opened read-only and the app does not use the network. The only thing it saves to disk is your choices, in a small preferences file.

## Reading the radar

With "Centro allargato" (expanded center) on, the distance from the center follows the square root of the value. Without it, if you almost always shoot at the same ISO, you would see a single spike and everything else squashed in the middle. Only the drawing changes: percentages and photo counts stay the real ones.

## Working on the code

To run it from source, with Flutter and your system's desktop tools already installed:

```sh
flutter run -d linux
```

On Windows and Mac, the last word becomes `windows` or `macos`.

`flutter test` checks the calculations. To check them on your own photos too:

```sh
FOTO=~/Pictures flutter test
```

The screenshots on this page are regenerated with `flutter test tool/schermate.dart`.

Every `v*` tag starts a [GitHub Action](.github/workflows/release.yml) that builds for Linux and Windows and publishes the release.

## License

Copyright © 2026 Emiliano Moriconi.

The code is released under the [GNU GPL v3.0](LICENSE): you can use, modify and redistribute it, but modified versions you distribute must stay open under the same license. The Barlow typeface has its own, the [SIL Open Font License](font/OFL.txt).
