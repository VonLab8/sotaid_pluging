import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sotaid_pluging/sotaid_pluging.dart';
import 'package:sotaid_pluging/sotaid_pluging_platform_interface.dart';
import 'package:sotaid_pluging/sotaid_pluging_method_channel.dart';
import 'package:sotaid_pluging/sotaid_plugin.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockSotaidPlugingPlatform
    with MockPlatformInterfaceMixin
    implements SotaidPlugingPlatform {
  bool _isSandboxMode = true; // Default to sandbox mode

  @override
  Future<String?> getPlatformVersion() => Future.value('42');

  @override
  Future<dynamic> invokeMethod(String method, [Map<String, dynamic>? arguments]) async {
    // Mock implementation for backward compatibility
    return null;
  }

  @override
  void initialize({bool sandboxMode = true, String? bearerToken}) {
    _isSandboxMode = sandboxMode;
  }

  @override
  Future<Map<String, dynamic>> createVerificationSession(Map<String, dynamic> sessionData, {File? documentFile}) async {
    return {
      'id': 'test_session_123',
      'status': 'created',
      'created_at': DateTime.now().toIso8601String(),
    };
  }

  @override
  Future<Map<String, dynamic>> verifyDocumentFront(String sessionId, Map<String, dynamic> verificationData) async {
    return {
      'status': 'requires_back',
      'message': 'Document front verified, back required',
    };
  }

  @override
  Future<Map<String, dynamic>> verifyDocumentBack(String sessionId, Map<String, dynamic> verificationData) async {
    return {
      'status': 'requires_face',
      'message': 'Document back verified, face verification required',
    };
  }

  @override
  Future<Map<String, dynamic>> verifyFace(String sessionId, Map<String, dynamic> verificationData, VerificationType verificationType) async {
    return {
      'status': 'verified',
      'message': 'Face verification completed successfully',
    };
  }

  @override
  Future<List<Map<String, dynamic>>> getCountries() async {
    return [
      {
        'id': 1,
        'lang': 'EN',
        'code': 'US',
        'alpha3_code': 'USA',
        'name': 'United States',
        'allowed_docs': ['passport', 'id_card', 'driver_license'],
        'flag': 'https://sotaid.sotaboost.com/flags/us.svg',
        'avatar': {'src': 'https://sotaid.sotaboost.com/flags/us.svg'},
        'documents': [
          {
            'name': 'Passport',
            'value': 'passport',
            'has_back': false,
          },
          {
            'name': 'ID Card',
            'value': 'id_card',
            'has_back': true,
          },
        ],
      },
      {
        'id': 2,
        'lang': 'EN',
        'code': 'FR',
        'alpha3_code': 'FRA',
        'name': 'France',
        'allowed_docs': ['passport', 'id_card'],
        'flag': 'https://sotaid.sotaboost.com/flags/fr.svg',
        'avatar': {'src': 'https://sotaid.sotaboost.com/flags/fr.svg'},
        'documents': [
          {
            'name': 'Passeport',
            'value': 'passport',
            'has_back': false,
          },
          {
            'name': 'Carte nationale d\'identité',
            'value': 'id_card',
            'has_back': true,
          },
        ],
      },
    ];
  }

  @override
  Future<Map<String, dynamic>> getVerificationStatus(String sessionId) async {
    return {
      'id': sessionId,
      'status': 'verified',
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
      'metadata': {
        'document_type': 'passport',
        'country_code': 'US',
      },
    };
  }

  @override
  Future<bool> checkCameraPermission() async {
    return true;
  }

  @override
  Future<bool> checkStoragePermission() async {
    return true;
  }

  @override
  Future<bool> requestCameraPermission() async {
    return true;
  }

  @override
  Future<bool> requestStoragePermission() async {
    return true;
  }
  
  @override
  Future<Map<String, dynamic>> createCustomer(Map<String, dynamic> customerData) {
    // TODO: implement createCustomer
    throw UnimplementedError();
  }
  
  @override
  Future<bool> deleteCustomer(String customerId) {
    // TODO: implement deleteCustomer
    throw UnimplementedError();
  }
  
  @override
  Future<Map<String, dynamic>> getCustomer(String customerId) {
    // TODO: implement getCustomer
    throw UnimplementedError();
  }
  
  @override
  Future<Map<String, dynamic>> getVerificationSession(String sessionId) {
    // TODO: implement getVerificationSession
    throw UnimplementedError();
  }
  
  @override
  Future<bool> isNfcAvailable() {
    // TODO: implement isNfcAvailable
    throw UnimplementedError();
  }
  
  @override
  Future<bool> isNfcEnabled() {
    // TODO: implement isNfcEnabled
    throw UnimplementedError();
  }
  
  @override
  Future<Map<String, dynamic>> listCustomers({String? email, int? limit}) {
    // TODO: implement listCustomers
    throw UnimplementedError();
  }
  
  @override
  Future<Map<String, dynamic>> listVerificationSessions({String? email, int? limit}) {
    // TODO: implement listVerificationSessions
    throw UnimplementedError();
  }
  
  @override
  Future<Map<String, dynamic>?> readNfcDocument(String documentType) {
    // TODO: implement readNfcDocument
    throw UnimplementedError();
  }
  
  @override
  Future<Map<String, dynamic>> updateCustomer(String customerId, Map<String, dynamic> customerData) {
    // TODO: implement updateCustomer
    throw UnimplementedError();
  }
  
  @override
  Future<Map<String, dynamic>> verifyNfcDocument(String sessionId, Map<String, dynamic> verificationData) {
    // TODO: implement verifyNfcDocument
    throw UnimplementedError();
  }
}

void main() {
  final SotaidPlugingPlatform initialPlatform = SotaidPlugingPlatform.instance;

  test('$MethodChannelSotaidPluging is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelSotaidPluging>());
  });

  test('getPlatformVersion', () async {
    SotaidPluging sotaidPlugingPlugin = SotaidPluging();
    MockSotaidPlugingPlatform fakePlatform = MockSotaidPlugingPlatform();
    SotaidPlugingPlatform.instance = fakePlatform;

    expect(await sotaidPlugingPlugin.getPlatformVersion(), '42');
  });

  group('SotaBoost API Tests', () {
    late SotaidPluging plugin;
    late MockSotaidPlugingPlatform mockPlatform;

    setUp(() {
      mockPlatform = MockSotaidPlugingPlatform();
      SotaidPlugingPlatform.instance = mockPlatform;
      plugin = SotaidPluging();
    });

    test('createVerificationSession', () async {
      final result = await plugin.createVerificationSession({
        'user_id': 'test_user',
        'created_at': DateTime.now().toIso8601String(),
      });

      expect(result['id'], 'test_session_123');
      expect(result['status'], 'created');
      expect(result['created_at'], isA<String>());
    });

    test('verifyDocumentFront', () async {
      final result = await plugin.verifyDocumentFront(
        'test_session_123',
        {
          'document_type': 'passport',
          'country_code': 'US',
          'photo': 'base64_encoded_image',
        },
      );

      expect(result['status'], 'requires_back');
      expect(result['message'], 'Document front verified, back required');
    });

    test('verifyDocumentBack', () async {
      final result = await plugin.verifyDocumentBack(
        'test_session_123',
        {
          'photo': 'base64_encoded_image',
        },
      );

      expect(result['status'], 'requires_face');
      expect(result['message'], 'Document back verified, face verification required');
    });

    test('verifyFace', () async {
      final result = await plugin.verifyFace(
        'test_session_123',
        {
          'video': 'base64_encoded_video',
        },
        VerificationType.id,
      );

      expect(result['status'], 'verified');
      expect(result['message'], 'Face verification completed successfully');
    });

    test('getCountries', () async {
      final result = await plugin.getCountries();

      expect(result, isA<List<Map<String, dynamic>>>());
      expect(result.length, 2);
      
      final usCountry = result.firstWhere((country) => country['code'] == 'US');
      expect(usCountry['name'], 'United States');
      expect(usCountry['allowed_docs'], contains('passport'));
      
      final frCountry = result.firstWhere((country) => country['code'] == 'FR');
      expect(frCountry['name'], 'France');
      expect(frCountry['allowed_docs'], contains('id_card'));
    });

    test('getVerificationStatus', () async {
      final result = await plugin.getVerificationStatus('test_session_123');

      expect(result['id'], 'test_session_123');
      expect(result['status'], 'verified');
      expect(result['created_at'], isA<String>());
      expect(result['updated_at'], isA<String>());
      expect(result['metadata'], isA<Map<String, dynamic>>());
    });
  });
}
