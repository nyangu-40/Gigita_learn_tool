// lib/utils/icon_converter.dart

import 'package:flutter/material.dart';

// 1. Create a map to convert the string name from your database to the IconData object.
final Map<String, IconData> _iconMap = {
  // Add all the string names you use in your Firestore/database here
  'book': Icons.book,
  'school': Icons.school,
  'computer': Icons.computer,
  'science': Icons.science,
  'music': Icons.music_note,
  'finance': Icons.attach_money,
  // Add more as needed...
};

// 2. The function to be called in your widgets
IconData getIconFromString(String iconName) {
  // Use the map to look up the icon, or return a default icon if the string is not found
  return _iconMap[iconName.toLowerCase()] ?? Icons.help_outline;
}
