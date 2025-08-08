import 'package:flutter/material.dart';

class IconHelper {
  // String'den IconData'ya dönüştürme
  static IconData getIconFromString(String iconName) {
    switch (iconName.toLowerCase()) {
      case 'compare_arrows':
        return Icons.compare_arrows;
      case 'new_releases':
        return Icons.new_releases;
      case 'security':
        return Icons.security;
      case 'speed':
        return Icons.speed;
      case 'shield':
        return Icons.shield;
      case 'psychology':
        return Icons.psychology;
      default:
        return Icons.article; // Varsayılan icon
    }
  }
  
  // IconData'dan String'e dönüştürme (API'ye gönderirken kullanılabilir)
  static String getStringFromIcon(IconData icon) {
    if (icon == Icons.compare_arrows) return 'compare_arrows';
    if (icon == Icons.new_releases) return 'new_releases';
    if (icon == Icons.security) return 'security';
    if (icon == Icons.speed) return 'speed';
    if (icon == Icons.shield) return 'shield';
    if (icon == Icons.psychology) return 'psychology';
    return 'article'; // Varsayılan
  }
}
