import 'package:flutter/material.dart';
import '../models/profile.dart';

class ProfileProvider with ChangeNotifier {
  final List<Profile> _profiles = [
    Profile(
      id: '1',
      name: 'Main',
      avatarUrl: 'https://images.unsplash.com/photo-1511367461989-f85a21fda167?w=200&h=200&fit=crop',
      color: Colors.blue,
    ),
    Profile(
      id: '2',
      name: 'Kids',
      avatarUrl: 'https://images.unsplash.com/photo-1595152772835-219674b2a8a6?w=200&h=200&fit=crop',
      color: Colors.green,
      isKids: true,
    ),
    Profile(
      id: '3',
      name: 'Guest',
      avatarUrl: 'https://images.unsplash.com/photo-1503023345310-bd7c1de61c7d?w=200&h=200&fit=crop',
      color: Colors.purple,
    ),
  ];

  Profile? _selectedProfile;

  List<Profile> get profiles => _profiles;
  Profile? get selectedProfile => _selectedProfile;

  void selectProfile(Profile profile) {
    _selectedProfile = profile;
    notifyListeners();
  }

  bool get canAddMore => _profiles.length < 7;

  void addProfile(String name, Color color, bool isKids) {
    if (!canAddMore) return;

    final newProfile = Profile(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      avatarUrl: 'https://images.unsplash.com/photo-1511367461989-f85a21fda167?w=200&h=200&fit=crop', // Default placeholder
      color: color,
      isKids: isKids,
    );

    _profiles.add(newProfile);
    notifyListeners();
  }

  void logout() {
    _selectedProfile = null;
    notifyListeners();
  }
}
