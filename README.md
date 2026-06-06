# TVLock

TVLock13 gives you an awesome TV turning off animation for when you lock your device. There's plenty of options so that you can customize the animation.

## Building

Use the normal Theos build to include the PreferenceBundle:

```sh
make
```

Build a standalone dylib with the SpringBoard settings shortcut and embedded settings panel:

```sh
make single
```

The standalone build uses the Logos internal Objective-C runtime generator and does not link against CydiaSubstrate, libsubstitute, or libhooker. Its output is:

```text
.theos/obj/debug/TVLock.dylib
```

`make single` defaults to a rootless arm64/arm64e build targeting iOS 15.0 with the latest available SDK. Override these defaults when needed:

```sh
make single \
  SINGLE_PACKAGE_SCHEME=rootless \
  SINGLE_TARGET=iphone:clang:16.5:15.0 \
  SINGLE_ARCHS="arm64 arm64e"
```
