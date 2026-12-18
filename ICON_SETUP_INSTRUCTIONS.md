# Icon Setup Instructions for TuckPro

Your custom shopping cart icon needs to be resized and placed in the following locations:

## Required Icon Sizes

| Density | Size | Path |
|---------|------|------|
| ldpi | 36x36 | `android/app/src/main/res/mipmap-ldpi/ic_launcher.png` |
| mdpi | 48x48 | `android/app/src/main/res/mipmap-mdpi/ic_launcher.png` |
| hdpi | 72x72 | `android/app/src/main/res/mipmap-hdpi/ic_launcher.png` |
| xhdpi | 96x96 | `android/app/src/main/res/mipmap-xhdpi/ic_launcher.png` |
| xxhdpi | 144x144 | `android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png` |
| xxxhdpi | 192x192 | `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png` |

## Steps

1. Save your icon as `icon.png` in the project root
2. Use an image editor (Photoshop, GIMP, online tool) to resize it to each of the above sizes
3. Place each resized version in its corresponding mipmap folder
4. Run `flutter clean && flutter pub get && flutter run` to rebuild

## Alternative: Use Online Tool

1. Go to: https://appicon.co/
2. Upload your icon (preferably 512x512 or larger)
3. Download the Android icons
4. Extract and copy to the `android/app/src/main/res/` folder

## Rebuilding After Icon Changes

```bash
flutter clean
flutter pub get
flutter run
```

The new icon should appear on your home screen after rebuilding.
