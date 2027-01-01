import 'package:flutter/services.dart';

class DeviceActionService {
  DeviceActionService._();

  static const MethodChannel _channel =
      MethodChannel('com.memento.memento/usage_stats');

  /// Builds an official `wa.me` deep link with URL-encoded pre-filled text.
  static Uri buildWhatsAppUri({
    required String phoneNumberWithCountryCode,
    required String message,
  }) {
    final digits = phoneNumberWithCountryCode.replaceAll(RegExp(r'[^0-9]'), '');
    final encoded = Uri.encodeComponent(message);
    return Uri.parse('https://wa.me/$digits?text=$encoded');
  }

  /// Launches an installed Android application by friendly name or package name.
  static Future<bool> openApp(String appNameOrPackage) async {
    try {
      return await _channel.invokeMethod<bool>('openApp', {
            'app': appNameOrPackage,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// Opens WhatsApp with a pre-filled message (or wa.me deep link if phone provided).
  static Future<bool> openWhatsAppShare({
    String? phone,
    required String message,
  }) async {
    try {
      return await _channel.invokeMethod<bool>('openWhatsAppMessage', {
            'phone': phone ?? '',
            'message': message,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// Opens Instagram's supported publishing/camera flow.
  static Future<bool> openInstagramPublish() async {
    return openApp('instagram');
  }
}
