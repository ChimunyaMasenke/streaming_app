import 'package:flutter/material.dart';

class Profile {
  final String id;
  final String name;
  final String avatarUrl;
  final Color color;
  final bool isKids;

  Profile({
    required this.id,
    required this.name,
    required this.avatarUrl,
    required this.color,
    this.isKids = false,
  });
}
