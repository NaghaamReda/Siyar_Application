import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

/// Lightweight, resilient ThemeMode controller that persists the user's
/// chosen appearance mode across app restarts without third-party dependencies.
class AppThemeModeController extends Notifier<ThemeMode> {
  static const String _fileName = 'theme_preference.json';
  File? _storageFile;

  @override
  ThemeMode build() {
    // Proactively kick off asynchronous persistence restoration
    _restoreSavedTheme();
    return ThemeMode.light;
  }

  Future<File?> _resolveFile() async {
    if (_storageFile != null) return _storageFile;
    if (kIsWeb) return null;

    try {
      final dir = await getApplicationDocumentsDirectory();
      _storageFile = File('${dir.path}/$_fileName');
      return _storageFile;
    } catch (e) {
      debugPrint('Warning: Could not resolve directory for theme persistence: $e');
      return null;
    }
  }

  Future<void> _restoreSavedTheme() async {
    try {
      final file = await _resolveFile();
      if (file != null && await file.exists()) {
        final content = await file.readAsString();
        final data = jsonDecode(content) as Map<String, dynamic>;
        final savedMode = data['themeMode'] as String?;
        if (savedMode != null) {
          final mode = ThemeMode.values.firstWhere(
            (m) => m.name == savedMode,
            orElse: () => ThemeMode.light,
          );
          state = mode;
        }
      }
    } catch (e) {
      debugPrint('Notice: Initializing default theme: $e');
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (state == mode) return;
    state = mode;

    try {
      final file = await _resolveFile();
      if (file != null) {
        final data = jsonEncode({'themeMode': mode.name});
        await file.writeAsString(data, flush: true);
      }
    } catch (e) {
      debugPrint('Warning: Could not persist theme preference: $e');
    }
  }

  Future<void> setLight() => setThemeMode(ThemeMode.light);
  Future<void> setDark() => setThemeMode(ThemeMode.dark);
  Future<void> setSystem() => setThemeMode(ThemeMode.system);

  void toggleTheme() {
    if (state == ThemeMode.dark) {
      setThemeMode(ThemeMode.light);
    } else {
      setThemeMode(ThemeMode.dark);
    }
  }
}

/// Global provider for application ThemeMode.
final appThemeModeProvider =
    NotifierProvider<AppThemeModeController, ThemeMode>(
  AppThemeModeController.new,
);
