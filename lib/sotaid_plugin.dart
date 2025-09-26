import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'sotaid_pluging.dart';
import 'verification_flow.dart';
import 'flows/shared/custom_face_recording_widget.dart';
// NFC reader plugin source code is now included directly in the main app
// import 'package:nfc_reader/nfc_reader.dart' as nfc_reader;

class SotaIdPlugin {
  final SotaidPluging _plugin = SotaidPluging();
  final ImagePicker _imagePicker = ImagePicker();
  
  /// Get current liveness detection type
  String get livenessDetectionType => _plugin.livenessDetectionType;

  /// Initialize the plugin with environment configuration and bearer token
  void initialize({bool sandboxMode = true, String? bearerToken, String livenessDetectionType = 'active'}) {
    _plugin.initialize(sandboxMode: sandboxMode, bearerToken: bearerToken, livenessDetectionType: livenessDetectionType);
  }

  /// Check if the app has necessary permissions
  Future<bool> checkPermissions() async {
    try {
      // Check camera and storage permissions
      final bool hasCameraPermission = await _plugin.checkCameraPermission();
      final bool hasStoragePermission = await _plugin.checkStoragePermission();
      
      print('Camera permission: $hasCameraPermission');
      print('Storage permission: $hasStoragePermission');
      
      return hasCameraPermission && hasStoragePermission;
    } catch (e) {
      print('Error checking permissions: $e');
      return false;
    }
  }

  /// Check camera permission
  Future<bool> checkCameraPermission() async {
    try {
      return await _plugin.checkCameraPermission();
    } catch (e) {
      print('Error checking camera permission: $e');
      return false;
    }
  }

  /// Check storage permission
  Future<bool> checkStoragePermission() async {
    try {
      return await _plugin.checkStoragePermission();
    } catch (e) {
      print('Error checking storage permission: $e');
      return false;
    }
  }

  /// Request camera permission
  Future<bool> requestCameraPermission() async {
    try {
      return await _plugin.requestCameraPermission();
    } catch (e) {
      print('Error requesting camera permission: $e');
      return false;
    }
  }

  /// Request storage permission
  Future<bool> requestStoragePermission() async {
    try {
      return await _plugin.requestStoragePermission();
    } catch (e) {
      print('Error requesting storage permission: $e');
      return false;
    }
  }

  /// Check if NFC is available on the device
  Future<bool> isNfcAvailable() async {
    try {
      return await _plugin.isNfcAvailable();
    } catch (e) {
      print('Error checking NFC availability: $e');
      return false;
    }
  }

  /// Check if NFC is enabled on the device
  Future<bool> isNfcEnabled() async {
    try {
      return await _plugin.isNfcEnabled();
    } catch (e) {
      print('Error checking NFC enabled status: $e');
      return false;
    }
  }

  /// Read NFC document
  Future<PersonDetails?> readNfcDocument(String documentType) async {
    try {
      // Call the NFC reader plugin directly through the platform channel
      // The NFC reader plugin is now included directly in the main app
      final result = await _plugin.readNfcDocument(documentType);
      
      if (result != null) {
        print('NFC document read successfully');
        print('Document info: $result');
        
        // Extract personDetails from the nested structure
        final personDetails = result['personDetails'] as Map<String, dynamic>?;
        final docType = result['docType'] as String?;
        
        if (personDetails != null) {
          // Convert the result to our PersonDetails
          return PersonDetails(
            name: personDetails['name'] ?? '',
            surname: personDetails['surname'] ?? '',
            personalNumber: personDetails['personal_number'] ?? '',
            gender: personDetails['gender'] ?? '',
            dateOfBirth: personDetails['date_of_birth'] ?? '',
            dateOfExpiry: personDetails['date_of_expiry'] ?? '',
            documentNumber: personDetails['document_number'] ?? '',
            nationality: personDetails['nationality'] ?? '',
            issuerAuthority: personDetails['issuer_authority'] ?? '',
            faceImageBase64: personDetails['faceImageBase64'] ?? '',
            documentType: personDetails['document_type'] ?? docType ?? '',
            documentCountry: personDetails['document_country'] ?? '',
            portraitImageBase64: personDetails['portraitImageBase64'] ?? '',
            signatureBase64: personDetails['signatureBase64'] ?? '',
            fingerprintsBase64: null, // Not provided by Android NFC activity
          );
        } else {
          print('No personDetails found in NFC result');
          return null;
        }
      } else {
        print('NFC reading returned null');
        return null;
      }
    } catch (e) {
      print('Error reading NFC document: $e');
      rethrow;
    }
  }

  /// Verify NFC document
  Future<VerificationResponse> verifyNfcDocument(
    String sessionId,
    String documentType,
    String countryCode,
    File faceVideo,
    PersonDetails documentInfo,
  ) async {
    try {
      final Map<String, dynamic> response = await _plugin.verifyNfcDocument(
        sessionId,
        {
          'document_type': documentType,
          'document_country': countryCode,
          'face_video': faceVideo,
          'document_face_image': documentInfo.faceImageBase64,
          'document_infos': documentInfo.toMap(),
        },
      );
      
      // Add sessionId to the response if it's not already present
      final responseWithSessionId = Map<String, dynamic>.from(response);
      if (!responseWithSessionId.containsKey('session_id')) {
        responseWithSessionId['session_id'] = sessionId;
      }
      
      return VerificationResponse.fromJson(responseWithSessionId);
    } catch (e) {
      throw Exception('Failed to verify NFC document: $e');
    }
  }

  /// Get available countries from the API
  Future<List<Country>> getCountries() async {
    try {
      final List<Map<String, dynamic>> countriesData = await _plugin.getCountries();
      return countriesData.map((data) => Country.fromJson(data)).toList();
    } catch (e) {
      throw Exception('Failed to get countries: $e');
    }
  }

  /// Create a new verification session
  Future<VerificationSession> createVerificationSession({
    required VerificationType verificationType,
    File? documentFile, // Required when verificationType is facematch
  }) async {
    // Validate that documentFile is provided when verification type is facematch
    if (verificationType == VerificationType.facematch && documentFile == null) {
      throw ArgumentError('documentFile is required when verificationType is facematch');
    }

    try {
      final sessionData = {
        'verification_type': verificationType.value,
        'created_at': DateTime.now().toIso8601String(),
      };

      final Map<String, dynamic> response = await _plugin.createVerificationSession(sessionData, documentFile: documentFile);
      return VerificationSession.fromJson(response);
    } catch (e) {
      throw Exception('Failed to create verification session: $e');
    }
  }

  /// Pick an image from gallery or camera
  Future<File?> pickImage({bool fromCamera = false}) async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      
      if (pickedFile != null) {
        return File(pickedFile.path);
      }
      return null;
    } catch (e) {
      print('Error picking image: $e');
      rethrow;
    }
  }

  /// Record a face video using custom camera interface
  Future<File?> recordFaceVideo(BuildContext context) async {
    try {
      return await Navigator.of(context).push<File>(
        MaterialPageRoute(
          builder: (context) => CustomFaceRecordingWidget(
            onVideoRecorded: (File video) {
              Navigator.of(context).pop(video);
            },
            onCancel: () {
              Navigator.of(context).pop(null);
            },
            livenessDetectionType: livenessDetectionType,
          ),
        ),
      );
    } catch (e) {
      print('Error recording video: $e');
      rethrow;
    }
  }

  /// Verify document front
  Future<VerificationResponse> verifyFront(
    String sessionId,
    String documentType,
    String countryCode,
    File photo,
  ) async {
    try {
      final Map<String, dynamic> response = await _plugin.verifyDocumentFront(
        sessionId,
        {
          'document_type': documentType,
          'document_country': countryCode,
          'photo': photo,
        },
      );
      return VerificationResponse.fromJson(response);
    } catch (e) {
      throw Exception('Failed to verify front: $e');
    }
  }

  /// Verify document back
  Future<VerificationResponse> verifyBack(
    String sessionId,
    File photo,
  ) async {
    try {
      final Map<String, dynamic> response = await _plugin.verifyDocumentBack(
        sessionId,
        {
          'photo': photo,
        },
      );
      return VerificationResponse.fromJson(response);
    } catch (e) {
      throw Exception('Failed to verify back: $e');
    }
  }

  /// Verify face
  Future<VerificationResponse> verifyFace(
    String sessionId,
    File video,
    VerificationType verificationType,
  ) async {
    try {
      final Map<String, dynamic> response = await _plugin.verifyFace(
        sessionId,
        {
          'video': video,
        },
        verificationType,
      );
      
      // Add sessionId to the response if it's not already present
      final responseWithSessionId = Map<String, dynamic>.from(response);
      if (!responseWithSessionId.containsKey('session_id')) {
        responseWithSessionId['session_id'] = sessionId;
      }
      
      return VerificationResponse.fromJson(responseWithSessionId);
    } catch (e) {
      throw Exception('Failed to verify face: $e');
    }
  }

  /// Get verification status
  Future<VerificationStatus> getVerificationStatus(String sessionId) async {
    try {
      final Map<String, dynamic> response = await _plugin.getVerificationStatus(sessionId);
      return VerificationStatus.fromJson(response);
    } catch (e) {
      throw Exception('Failed to get verification status: $e');
    }
  }

  /// Store pending verification session for manual verification
  Future<void> storePendingSession(VerificationResponse response) async {
    if (response.status == 'requires_manual_verification' && response.sessionId != null) {
      try {
        final sessionData = {
          'session_id': response.sessionId,
          'status': response.status,
          'message': response.message,
          'created_at': DateTime.now().toIso8601String(),
        };
        
        // Store in SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('pending_verification_session', jsonEncode(sessionData));
        print('Storing pending session: ${response.sessionId}');
      } catch (e) {
        print('Error storing pending session: $e');
      }
    }
  }

  /// Check if there's a pending manual verification
  Future<Map<String, dynamic>?> getPendingSession() async {
    try {
      // Check for stored pending session
      final prefs = await SharedPreferences.getInstance();
      final sessionJson = prefs.getString('pending_verification_session');
      
      if (sessionJson != null) {
        final sessionData = jsonDecode(sessionJson) as Map<String, dynamic>;
        print('Found pending session: ${sessionData['session_id']}');
        return sessionData;
      }
      
      print('No pending sessions found');
      return null;
    } catch (e) {
      print('Error checking pending sessions: $e');
      return null;
    }
  }

  /// Clear pending verification session
  Future<void> clearPendingSession() async {
    try {
      // Clear stored pending session
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('pending_verification_session');
      print('Clearing pending session...');
    } catch (e) {
      print('Error clearing pending session: $e');
    }
  }

  /// Show dialog for pending verification choice
  Future<bool?> showPendingVerificationDialog(BuildContext context) async {
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Vérification en cours'),
          content: Text(
            'Vous avez une vérification en cours qui nécessite une validation manuelle. '
            'Que souhaitez-vous faire ?'
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false), // Check status
              child: Text('Vérifier le statut'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true), // Start new verification
              child: Text('Nouvelle vérification'),
            ),
          ],
        );
      },
    );
  }

  /// Start the verification flow with app-controlled verification type
  /// The app decides whether to show complete verification or face-only verification
  Future<void> startVerificationFlow({
    required BuildContext context,
    required VerificationType verificationType,
    File? documentFile, // Required when verificationType is facematch
    Function(VerificationResponse)? onVerificationComplete,
    Function(String)? onError,
  }) async {
    // Validate that documentFile is provided when verification type is facematch
    if (verificationType == VerificationType.facematch && documentFile == null) {
      throw ArgumentError('documentFile is required when verificationType is facematch');
    }

    // Bearer token must be provided via initialize() once by the host app

    // Check for pending manual verification
    final pendingSession = await getPendingSession();
    if (pendingSession != null) {
      final shouldStartNew = await showPendingVerificationDialog(context);
      if (shouldStartNew == null) {
        // User dismissed dialog, don't proceed
        return;
      } else if (shouldStartNew == false) {
        // User wants to check status, handle in main app
        if (pendingSession['session_id'] != null) {
          onVerificationComplete?.call(VerificationResponse(
            status: 'check_pending_status',
            sessionId: pendingSession['session_id'],
            message: 'Check pending verification status',
          ));
        }
        return;
      } else {
        // User wants to start new verification, clear pending session
        await clearPendingSession();
      }
    }

    // Show the verification flow with the specified verification type
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => SotaIdVerificationFlow(
          verificationType: verificationType,
          documentFile: documentFile,
          plugin: this, // Pass this plugin instance that already has the token
          onVerificationComplete: (response) async {
            // Store session if manual verification is required
            if (response.status == 'requires_manual_verification') {
              await storePendingSession(response);
            }
            onVerificationComplete?.call(response);
          },
          onError: onError,
        ),
      ),
    );
  }

  /// Start complete verification flow (document + face)
  Future<void> startCompleteVerification({
    required BuildContext context,
    Function(VerificationResponse)? onVerificationComplete,
    Function(String)? onError,
  }) async {
    await startVerificationFlow(
      context: context,
      verificationType: VerificationType.id,
      onVerificationComplete: onVerificationComplete,
      onError: onError,
    );
  }

  /// Start face-only verification flow
  Future<void> startFaceVerification({
    required BuildContext context,
    required File documentFile,
    Function(VerificationResponse)? onVerificationComplete,
    Function(String)? onError,
  }) async {
    await startVerificationFlow(
      context: context,
      verificationType: VerificationType.facematch,
      documentFile: documentFile,
      onVerificationComplete: onVerificationComplete,
      onError: onError,
    );
  }

  /// Start liveness-only verification flow
  Future<void> startLivenessVerification({
    required BuildContext context,
    Function(VerificationResponse)? onVerificationComplete,
    Function(String)? onError,
  }) async {
    await startVerificationFlow(
      context: context,
      verificationType: VerificationType.liveness,
      onVerificationComplete: onVerificationComplete,
      onError: onError,
    );
  }
}

// Verification type enum
enum VerificationType {
  id('id'),
  facematch('facematch'),
  liveness('liveness');

  const VerificationType(this.value);
  final String value;

  static VerificationType fromString(String value) {
    return values.firstWhere(
      (type) => type.value == value,
      orElse: () => throw ArgumentError('Invalid verification type: $value'),
    );
  }
}

// Data models
class Country {
  final int id;
  final String lang;
  final String code;
  final String alpha3Code;
  final String name;
  final List<String> allowedDocs;
  final String flag;
  final Map<String, dynamic> avatar;
  final List<DocumentType> documents;

  Country({
    required this.id,
    required this.lang,
    required this.code,
    required this.alpha3Code,
    required this.name,
    required this.allowedDocs,
    required this.flag,
    required this.avatar,
    required this.documents,
  });

  factory Country.fromJson(Map<String, dynamic> json) {
    return Country(
      id: json['id'],
      lang: json['lang'],
      code: json['code'],
      alpha3Code: json['alpha3_code'],
      name: json['name'],
      allowedDocs: List<String>.from(json['allowed_docs']),
      flag: json['flag'],
      avatar: json['avatar'],
      documents: (json['documents'] as List)
          .map((doc) => DocumentType.fromJson(doc))
          .toList(),
    );
  }

  List<String> get documentTypes => documents.map((doc) => doc.value).toList();
}

class DocumentType {
  final String name;
  final String value;
  final bool hasBack;

  DocumentType({
    required this.name,
    required this.value,
    required this.hasBack,
  });

  factory DocumentType.fromJson(Map<String, dynamic> json) {
    return DocumentType(
      name: json['name'],
      value: json['value'],
      hasBack: json['has_back'] ?? false,
    );
  }
}

class VerificationSession {
  final String id;
  final String status;
  final VerificationType verificationType;
  final DateTime createdAt;
  final DateTime? updatedAt;

  VerificationSession({
    required this.id,
    required this.status,
    required this.verificationType,
    required this.createdAt,
    this.updatedAt,
  });

  factory VerificationSession.fromJson(Map<String, dynamic> json) {
    return VerificationSession(
      id: json['id'],
      status: json['status'],
      verificationType: VerificationType.fromString(json['verification_type'] ?? 'id'),
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: json['updated_at'] != null 
          ? DateTime.parse(json['updated_at'])
          : null,
    );
  }
}

class VerificationResponse {
  final String status;
  final Map<String, dynamic>? errors;
  final String? message;
  final String? sessionId; // Add session ID for manual verification

  VerificationResponse({
    required this.status,
    this.errors,
    this.message,
    this.sessionId,
  });

  factory VerificationResponse.fromJson(Map<String, dynamic> json) {
    return VerificationResponse(
      status: json['status'],
      errors: json['errors'],
      message: json['message'],
      sessionId: json['session_id'], // Extract session ID from response
    );
  }
}

class VerificationStatus {
  final String id;
  final String status;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final Map<String, dynamic>? metadata;

  VerificationStatus({
    required this.id,
    required this.status,
    required this.createdAt,
    this.updatedAt,
    this.metadata,
  });

  factory VerificationStatus.fromJson(Map<String, dynamic> json) {
    return VerificationStatus(
      id: json['id'],
      status: json['status'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: json['updated_at'] != null 
          ? DateTime.parse(json['updated_at'])
          : null,
      metadata: json['metadata'],
    );
  }
}

/// Data model for person details extracted from NFC document
class PersonDetails {
  final String? name;
  final String? surname;
  final String? personalNumber;
  final String? gender;
  final String? dateOfBirth;
  final String? dateOfExpiry;
  final String? documentNumber;
  final String? nationality;
  final String? issuerAuthority;
  final String? faceImageBase64;
  final String? documentType;
  final String? documentCountry;
  final String? portraitImageBase64;
  final String? signatureBase64;
  final List<String>? fingerprintsBase64;

  PersonDetails({
    this.name,
    this.surname,
    this.personalNumber,
    this.gender,
    this.dateOfBirth,
    this.dateOfExpiry,
    this.documentNumber,
    this.nationality,
    this.issuerAuthority,
    this.faceImageBase64,
    this.documentType,
    this.documentCountry,
    this.portraitImageBase64,
    this.signatureBase64,
    this.fingerprintsBase64,
  });

  factory PersonDetails.fromMap(Map<String, dynamic> map) {
    return PersonDetails(
      name: map['name'],
      surname: map['surname'],
      personalNumber: map['personal_number'],
      gender: map['gender'],
      dateOfBirth: map['date_of_birth'],
      dateOfExpiry: map['date_of_expiry'],
      documentNumber: map['document_number'],
      nationality: map['nationality'],
      issuerAuthority: map['issuer_authority'],
      documentType: map['document_type'],
      documentCountry: map['document_country'],
      faceImageBase64: map['faceImageBase64'] ?? map['face_image_base64'],
      portraitImageBase64:
          map['portraitImageBase64'] ?? map['portrait_image_base64'],
      signatureBase64: map['signatureBase64'] ?? map['signature_base64'],
      fingerprintsBase64: null, // Not currently implemented in Android version
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'surname': surname,
      'personal_number': personalNumber,
      'gender': gender,
      'date_of_birth': dateOfBirth,
      'date_of_expiry': dateOfExpiry,
      'document_number': documentNumber,
      'nationality': nationality,
      'issuer_authority': issuerAuthority,
      'face_image_base64': faceImageBase64,
      'document_type': documentType,
      'document_country': documentCountry,
      'portrait_image_base64': portraitImageBase64,
      'signature_base64': signatureBase64,
      'fingerprints_base64': fingerprintsBase64,
    };
  }
} 