import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sotaid_pluging/sotaid_pluging_method_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  MethodChannelSotaidPluging platform = MethodChannelSotaidPluging();
  const MethodChannel channel = MethodChannel('sotaid_pluging');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (MethodCall methodCall) async {
        return '42';
      },
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  test('getPlatformVersion', () async {
    expect(await platform.getPlatformVersion(), '42');
  });
}
