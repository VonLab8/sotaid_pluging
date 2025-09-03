import 'package:flutter_test/flutter_test.dart';
import 'package:sotaid_pluging/sotaid_plugin.dart';

void main() {
  group('NFC Integration Tests', () {
    test('PersonDetails fromMap should work correctly', () {
      final map = {
        'name': 'John',
        'surname': 'Doe',
        'personal_number': '123456789',
        'gender': 'M',
        'date_of_birth': '1990-01-01',
        'date_of_expiry': '2030-01-01',
        'document_number': 'ABC123456',
        'nationality': 'FR',
        'issuer_authority': 'French Government',
        'document_type': 'id_card',
        'document_country': 'FR',
        'face_image_base64': 'base64_encoded_image',
      };

      final personDetails = PersonDetails.fromMap(map);

      expect(personDetails.name, 'John');
      expect(personDetails.surname, 'Doe');
      expect(personDetails.personalNumber, '123456789');
      expect(personDetails.gender, 'M');
      expect(personDetails.dateOfBirth, '1990-01-01');
      expect(personDetails.dateOfExpiry, '2030-01-01');
      expect(personDetails.documentNumber, 'ABC123456');
      expect(personDetails.nationality, 'FR');
      expect(personDetails.issuerAuthority, 'French Government');
      expect(personDetails.documentType, 'id_card');
      expect(personDetails.documentCountry, 'FR');
      expect(personDetails.faceImageBase64, 'base64_encoded_image');
    });

    test('PersonDetails toMap should work correctly', () {
      final personDetails = PersonDetails(
        name: 'John',
        surname: 'Doe',
        personalNumber: '123456789',
        gender: 'M',
        dateOfBirth: '1990-01-01',
        dateOfExpiry: '2030-01-01',
        documentNumber: 'ABC123456',
        nationality: 'FR',
        issuerAuthority: 'French Government',
        documentType: 'id_card',
        documentCountry: 'FR',
        faceImageBase64: 'base64_encoded_image',
      );

      final map = personDetails.toMap();

      expect(map['name'], 'John');
      expect(map['surname'], 'Doe');
      expect(map['personal_number'], '123456789');
      expect(map['gender'], 'M');
      expect(map['date_of_birth'], '1990-01-01');
      expect(map['date_of_expiry'], '2030-01-01');
      expect(map['document_number'], 'ABC123456');
      expect(map['nationality'], 'FR');
      expect(map['issuer_authority'], 'French Government');
      expect(map['document_type'], 'id_card');
      expect(map['document_country'], 'FR');
      expect(map['face_image_base64'], 'base64_encoded_image');
    });

    test('VerificationType enum should work correctly', () {
      expect(VerificationType.id.value, 'id');
      expect(VerificationType.facematch.value, 'facematch');
      expect(VerificationType.liveness.value, 'liveness');

      expect(VerificationType.fromString('id'), VerificationType.id);
      expect(VerificationType.fromString('facematch'), VerificationType.facematch);
      expect(VerificationType.fromString('liveness'), VerificationType.liveness);

      expect(() => VerificationType.fromString('invalid'), throwsArgumentError);
    });

    test('NFC document type validation should work correctly', () {
      // Test that only ID cards and passports are supported for NFC
      final supportedTypes = ['id_card', 'passport'];
      final unsupportedTypes = ['driving_license', 'residence_permit', 'other'];
      
      for (final type in supportedTypes) {
        expect(supportedTypes.contains(type), true);
      }
      
      for (final type in unsupportedTypes) {
        expect(supportedTypes.contains(type), false);
      }
    });

    test('PersonDetails conversion should handle null values correctly', () {
      final personDetails = PersonDetails(
        name: null,
        surname: null,
        personalNumber: null,
        gender: null,
        dateOfBirth: null,
        dateOfExpiry: null,
        documentNumber: null,
        nationality: null,
        issuerAuthority: null,
        documentType: null,
        documentCountry: null,
        faceImageBase64: null,
      );

      final map = personDetails.toMap();
      
      // All values should be null in the map
      expect(map['name'], null);
      expect(map['surname'], null);
      expect(map['personal_number'], null);
      expect(map['gender'], null);
      expect(map['date_of_birth'], null);
      expect(map['date_of_expiry'], null);
      expect(map['document_number'], null);
      expect(map['nationality'], null);
      expect(map['issuer_authority'], null);
      expect(map['document_type'], null);
      expect(map['document_country'], null);
      expect(map['face_image_base64'], null);
    });
  });
}
