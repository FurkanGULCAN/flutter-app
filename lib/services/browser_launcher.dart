import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

class BrowserLauncher {
  static const MethodChannel _channel = MethodChannel('browser_launcher');

  static Future<bool> launchUrl(String url) async {
    try {
      if (kIsWeb) {
        // Web için farklı implementasyon gerekli (dart:html kullanarak)
        return false;
      }
      
      final bool result = await _channel.invokeMethod('launchUrl', {'url': url});
      return result;
    } catch (e) {
      print('Browser launcher error: $e');
      return false;
    }
  }
}
