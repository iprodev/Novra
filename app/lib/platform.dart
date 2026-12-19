// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Whether the app runs on a computer, where its engine is the system's
/// service, rather than on a phone, where the engine is in the app. Tests
/// set it to see the app as either.
bool onDesktop = !kIsWeb && (Platform.isLinux || Platform.isMacOS || Platform.isWindows);

/// Whether the system's proxy settings can be pointed at the engine, for
/// the proxy mode: macOS and Windows, where browsers follow them.
bool systemProxyHere = !kIsWeb && (Platform.isMacOS || Platform.isWindows);

/// The file of a release that installs the app on this computer; empty
/// where there is none.
String desktopFile = kIsWeb
    ? ''
    : Platform.isWindows
        ? (Abi.current() == Abi.windowsArm64 ? 'Novra-windows-arm64-setup.exe' : 'Novra-windows-x64-setup.exe')
        : Platform.isMacOS
            ? 'Novra-macos-universal.dmg'
            : _appImage
                ? (Abi.current() == Abi.linuxArm64 ? 'Novra-linux-arm64.AppImage' : 'Novra-linux-x64.AppImage')
                : '';

/// Whether the app runs from an AppImage, which carries its engine.
bool get _appImage => !kIsWeb && Platform.isLinux && (Platform.environment['APPIMAGE'] ?? '').isNotEmpty;

/// Whether the app installs its engine itself (novrad install), asking for
/// the computer's password: macOS, Windows, and Linux from the AppImage. A
/// package installs it otherwise.
bool installsEngine = !kIsWeb && (Platform.isMacOS || Platform.isWindows || _appImage);
