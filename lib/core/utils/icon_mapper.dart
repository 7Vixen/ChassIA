import 'package:flutter/material.dart';

/// Convertit les noms d'icônes renvoyés par le backend en icônes Material.
IconData appIcon(String name) {
  switch (name) {
    case 'home':
      return Icons.home_outlined;
    case 'kitchen':
    case 'restaurant':
      return Icons.restaurant_outlined;
    case 'pets':
    case 'animals':
      return Icons.pets_outlined;
    case 'car':
    case 'vehicles':
      return Icons.directions_car_outlined;
    case 'checkroom':
    case 'clothes':
      return Icons.checkroom_outlined;
    case 'park':
    case 'nature':
      return Icons.park_outlined;
    case 'shuffle':
      return Icons.shuffle;
    case 'camera':
      return Icons.photo_camera_outlined;
    case 'timer':
    case 'speed':
      return Icons.timer_outlined;
    case 'star':
      return Icons.star_outline_rounded;
    case 'category':
    default:
      return Icons.category_outlined;
  }
}
