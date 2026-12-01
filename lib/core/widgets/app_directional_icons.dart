import 'package:flutter/material.dart';

/// Semantic, RTL-aware directional icon helpers.
///
/// In Arabic / RTL layouts:
/// - Reading and progression flows from Right to Left.
/// - "Back / Return / Previous" points to the RIGHT (toward earlier content).
/// - "Next / Drill-in / Forward" points to the LEFT (toward deeper/next content).
class AppDirectionalIcons {
  const AppDirectionalIcons._();

  /// Arrow indicating navigation backward / return.
  /// Points RIGHT in RTL, LEFT in LTR.
  /// Standard [Icons.arrow_back] has matchTextDirection: true, so Flutter mirrors it automatically.
  static IconData back(BuildContext context) => Icons.arrow_back;

  /// Arrow indicating drill-in / advance forward.
  /// Points LEFT in RTL, RIGHT in LTR.
  /// Standard [Icons.arrow_forward] has matchTextDirection: true, so Flutter mirrors it automatically.
  static IconData forward(BuildContext context) => Icons.arrow_forward;

  /// Chevron indicating drill-in disclosure (iOS style).
  /// Points LEFT (<) in RTL, RIGHT (>) in LTR.
  /// Standard [Icons.arrow_forward_ios] has matchTextDirection: true, so Flutter mirrors it automatically.
  static IconData chevronForward(BuildContext context) => Icons.arrow_forward_ios;

  /// Chevron indicating return disclosure (iOS style).
  /// Points RIGHT (>) in RTL, LEFT (<) in LTR.
  /// Standard [Icons.arrow_back_ios] has matchTextDirection: true, so Flutter mirrors it automatically.
  static IconData chevronBack(BuildContext context) => Icons.arrow_back_ios;

  /// Semantic, RTL-aware login icon.
  /// In RTL (Arabic), entrance vector flows from right-to-left.
  static Widget login(
    BuildContext context, {
    Color? color,
    double size = 18,
  }) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    if (isRtl) {
      return Transform.flip(
        flipX: true,
        child: Icon(Icons.login, color: color, size: size),
      );
    }
    return Icon(Icons.login, color: color, size: size);
  }

  /// Semantic, RTL-aware logout icon.
  /// In RTL (Arabic), exit vector flows in the semantic direction.
  static Widget logout(
    BuildContext context, {
    Color? color,
    double size = 18,
  }) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    if (isRtl) {
      return Transform.flip(
        flipX: true,
        child: Icon(Icons.logout, color: color, size: size),
      );
    }
    return Icon(Icons.logout, color: color, size: size);
  }
}

