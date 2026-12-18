import 'package:flutter/material.dart';

class StatData {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const StatData(this.label, this.value, this.icon, this.color);
}

class QuickItem {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const QuickItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
}

class ActivityItem {
  final IconData icon;
  final String label;
  final String time;
  final Color color;
  const ActivityItem(this.icon, this.label, this.time, this.color);
}

class ProfilEntry {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const ProfilEntry(this.icon, this.label, this.onTap);
}
