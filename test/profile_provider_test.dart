import 'package:flutter_test/flutter_test.dart';
import 'package:streaming_app/providers/profile_provider.dart';
import 'package:flutter/material.dart';

void main() {
  group('ProfileProvider Tests', () {
    test('Initial profile count should be 3', () {
      final provider = ProfileProvider();
      expect(provider.profiles.length, 3);
    });

    test('Should allow adding profiles up to 7', () {
      final provider = ProfileProvider();
      provider.addProfile('Test 4', Colors.red, false);
      provider.addProfile('Test 5', Colors.red, false);
      provider.addProfile('Test 6', Colors.red, false);
      provider.addProfile('Test 7', Colors.red, false);
      expect(provider.profiles.length, 7);
      expect(provider.canAddMore, false);
    });

    test('Should not add more than 7 profiles', () {
      final provider = ProfileProvider();
      for (var i = 0; i < 10; i++) {
        provider.addProfile('Test $i', Colors.red, false);
      }
      expect(provider.profiles.length, 7);
    });

    test('Selecting a profile updates selectedProfile', () {
      final provider = ProfileProvider();
      final profile = provider.profiles[0];
      provider.selectProfile(profile);
      expect(provider.selectedProfile, profile);
    });

    test('Logout clears selectedProfile', () {
      final provider = ProfileProvider();
      provider.selectProfile(provider.profiles[0]);
      provider.logout();
      expect(provider.selectedProfile, null);
    });
  });
}
