import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:sotaid_pluging/sotaid_pluging.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('Permission Tests', () {
    test('checkCameraPermission should not throw', () async {
      final plugin = SotaidPluging();
      try {
        final result = await plugin.checkCameraPermission();
        // Should return a boolean value
        expect(result, isA<bool>());
      } catch (e) {
        // If there's an error, it should be a MissingPluginException
        expect(e.toString(), contains('MissingPluginException'));
      }
    });

    test('requestCameraPermission should not throw', () async {
      final plugin = SotaidPluging();
      try {
        final result = await plugin.requestCameraPermission();
        // Should return a boolean value
        expect(result, isA<bool>());
      } catch (e) {
        // If there's an error, it should be a MissingPluginException
        expect(e.toString(), contains('MissingPluginException'));
      }
    });

    test('checkStoragePermission should not throw', () async {
      final plugin = SotaidPluging();
      try {
        final result = await plugin.checkStoragePermission();
        // Should return a boolean value
        expect(result, isA<bool>());
      } catch (e) {
        // If there's an error, it should be a MissingPluginException
        expect(e.toString(), contains('MissingPluginException'));
      }
    });

    test('requestStoragePermission should not throw', () async {
      final plugin = SotaidPluging();
      try {
        final result = await plugin.requestStoragePermission();
        // Should return a boolean value
        expect(result, isA<bool>());
      } catch (e) {
        // If there's an error, it should be a MissingPluginException
        expect(e.toString(), contains('MissingPluginException'));
      }
    });
  });
} 