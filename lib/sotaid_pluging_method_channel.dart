import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:http_parser/http_parser.dart';
import 'package:dio/dio.dart';
import 'dart:typed_data';

import 'sotaid_pluging_platform_interface.dart';
import 'sotaid_plugin.dart';

/// An implementation of [SotaidPlugingPlatform] that uses method channels.
class MethodChannelSotaidPluging extends SotaidPlugingPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('sotaid_pluging');

  // Base URLs for SotaBoost API
  static const String _baseApiUrl = 'https://api.sotaboost.com';
  static const String _baseAppUrl = 'https://app.sotaboost.com';
  
  // Base URL for SotaID API
  static const String _sotaidApiUrl = 'https://api.sotaid.com';
  
  // Environment mode and authentication
  // bool _isSandboxMode = true; // Default to sandbox mode
  String? _bearerToken;
  String _livenessDetectionType = 'active'; // Default to active

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>('getPlatformVersion');
    return version;
  }

  @override
  Future<dynamic> invokeMethod(String method, [Map<String, dynamic>? arguments]) async {
    return await methodChannel.invokeMethod(method, arguments);
  }

  /// Initialize the plugin with environment configuration and bearer token
  @override
  void initialize({bool sandboxMode = true, String? bearerToken, String livenessDetectionType = 'active'}) {
    // _isSandboxMode = sandboxMode;
    _bearerToken = bearerToken;
    _livenessDetectionType = livenessDetectionType;
  }

  /// Check if bearer token is valid
  bool get _hasValidBearerToken => _bearerToken != null && _bearerToken!.isNotEmpty;
  
  /// Get current liveness detection type
  String get livenessDetectionType => _livenessDetectionType;

  /// Get device language for Accept-Language header
  String getDeviceLanguage() {
    try {
      final locale = Platform.localeName; // Gets device locale (e.g., "fr_FR", "en_US")
      return locale.split('_')[0]; // Extract language code (e.g., "fr", "en")
    } catch (e) {
      // Fallback to French if locale detection fails
      return 'fr';
    }
  }

  /// Get headers with bearer token and Accept-Language if available
  Map<String, String> getHeaders() {
    final headers = {
      'Content-Type': 'application/json',
      'Accept-Language': getDeviceLanguage(), // Add device language header
    };
    
    if (_hasValidBearerToken) {
      headers['Authorization'] = 'Bearer $_bearerToken';
    }
    
    return headers;
  }

  /// Get headers for multipart requests with bearer token and Accept-Language
  Map<String, String> getMultipartHeaders() {
    final headers = {
      'Accept-Language': getDeviceLanguage(), // Add device language header
    };
    
    if (_hasValidBearerToken) {
      headers['Authorization'] = 'Bearer $_bearerToken';
    }
    
    return headers;
  }

  @override
  Future<Map<String, dynamic>> createVerificationSession(Map<String, dynamic> sessionData, {File? documentFile}) async {
    try {
      if (documentFile != null) {
        // Create multipart request when document file is provided (for facematch)
        final request = http.MultipartRequest(
          'POST',
          Uri.parse('$_baseApiUrl/verification_sessions'),
        );

        // Add headers including Accept-Language
        final headers = getMultipartHeaders();   
        request.headers.addAll(headers);

        // Add session data fields
        sessionData.forEach((key, value) {
          request.fields[key] = value.toString();
        });
        
        // Add liveness detection type
        request.fields['liveness_detection_type'] = _livenessDetectionType;

        // Add document file
        final documentStream = http.ByteStream(documentFile.openRead());
        final documentLength = await documentFile.length();
        
        request.files.add(http.MultipartFile(
          'document_file',
          documentStream,
          documentLength,
          filename: documentFile.path.split('/').last,
        ));

        final streamedResponse = await request.send().timeout(const Duration(minutes: 2));
        final response = await http.Response.fromStream(streamedResponse);

        if (response.statusCode == 200 || response.statusCode == 201) {
          final responseData = jsonDecode(response.body);
          print('=== API RESPONSE: CREATE VERIFICATION SESSION ===');
          print('Status Code: ${response.statusCode}');
          print('Response Data: $responseData');
          print('=====================================');
          return responseData;
        } else {
          print('=== API ERROR: CREATE VERIFICATION SESSION ===');
          print('Status Code: ${response.statusCode}');
          print('Error Body: ${response.body}');
          print('=====================================');
          throw Exception('Failed to create verification session: ${response.statusCode}');
        }
      } else {
        // Standard JSON request when no document file
        // Add liveness detection type to session data
        sessionData['liveness_detection_type'] = _livenessDetectionType;
        
        final headers = getHeaders();
        print('🔑 createVerificationSession: JSON request headers: $headers');
        print('🔑 createVerificationSession: Request URL: $_baseApiUrl/verification_sessions');
        print('🔑 createVerificationSession: Request body: $sessionData');
        
        // Double-check token availability right before request
        print('🔑 Final token check before HTTP request:');
        print('🔑 _bearerToken: $_bearerToken');
        print('🔑 _hasValidBearerToken: ${_hasValidBearerToken}');
        print('🔑 Authorization header in headers: ${headers['Authorization']}');
        
        print('🔑 About to make HTTP POST request:');
        print('🔑 URL: $_baseApiUrl/verification_sessions');
        print('🔑 Headers: $headers');
        print('🔑 Body: ${jsonEncode(sessionData)}');
        
        // Try using Dio instead of http package to see if that helps
        try {
          final dio = Dio(BaseOptions(
            connectTimeout: const Duration(seconds: 30),
            receiveTimeout: const Duration(minutes: 2),
            sendTimeout: const Duration(minutes: 1),
          ));
          dio.options.headers.addAll(headers);
          
          print('🔑 Using Dio for HTTP request');
          final response = await dio.post(
            '$_baseApiUrl/verification_sessions',
            data: sessionData,
          );
          
          print('🔑 Dio Response received:');
          print('🔑 Status Code: ${response.statusCode}');
          print('🔑 Response Headers: ${response.headers}');
          print('🔑 Response Data: ${response.data}');
          
          if (response.statusCode == 200 || response.statusCode == 201) {
            final responseData = response.data;
            print('=== API RESPONSE: CREATE VERIFICATION SESSION (NO DOCUMENT) - DIO ===');
            print('Status Code: ${response.statusCode}');
            print('Response Data: $responseData');
            print('=====================================');
            return responseData;
          } else {
            print('=== API ERROR: CREATE VERIFICATION SESSION (NO DOCUMENT) - DIO ===');
            print('Status Code: ${response.statusCode}');
            print('Error Data: ${response.data}');
            print('=====================================');
            throw Exception('Failed to create verification session: ${response.statusCode}');
          }
        } catch (dioError) {
          print('🔑 Dio request failed, falling back to http package: $dioError');
          
          final httpResponse = await http.post(
            Uri.parse('$_baseApiUrl/verification_sessions'),
            headers: headers,
            body: jsonEncode(sessionData),
          ).timeout(const Duration(minutes: 2));
          
          print('🔑 HTTP Response received:');
          print('🔑 Status Code: ${httpResponse.statusCode}');
          print('🔑 Response Headers: ${httpResponse.headers}');
          print('🔑 Response Body: ${httpResponse.body}');
          
          if (httpResponse.statusCode == 200 || httpResponse.statusCode == 201) {
            final responseData = jsonDecode(httpResponse.body);
            print('=== API RESPONSE: CREATE VERIFICATION SESSION (NO DOCUMENT) ===');
            print('Status Code: ${httpResponse.statusCode}');
            print('Response Data: $responseData');
            print('=====================================');
            return responseData;
          } else {
            print('=== API ERROR: CREATE VERIFICATION SESSION (NO DOCUMENT) ===');
            print('Status Code: ${httpResponse.statusCode}');
            print('Error Body: ${httpResponse.body}');
            print('=====================================');
            throw Exception('Failed to create verification session: ${httpResponse.statusCode}');
          }
        }
      }
    } catch (e) {
      throw Exception('Error creating verification session: $e');
    }
  }

  @override
  Future<Map<String, dynamic>> verifyDocumentFront(String sessionId, Map<String, dynamic> verificationData) async {
    try {
      // Create multipart request for form-data
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$_baseAppUrl/verify/front/$sessionId'),
      );

      // Add bearer token if available
      if (_hasValidBearerToken) {
        request.headers['Authorization'] = 'Bearer $_bearerToken';
      }

      // Add text fields
      request.fields['document_type'] = verificationData['document_type'] as String;
      request.fields['document_country'] = verificationData['document_country'] as String;

      // Add photo file
      if (verificationData['photo'] is File) {
        final photoFile = verificationData['photo'] as File;
        final photoStream = http.ByteStream(photoFile.openRead());
        final photoLength = await photoFile.length();
        
        request.files.add(http.MultipartFile(
          'photo',
          photoStream,
          photoLength,
          filename: photoFile.path.split('/').last,
        ));
      } else if (verificationData['photo'] is String) {
        // Handle base64 string
        final photoBytes = base64Decode(verificationData['photo'] as String);
        request.files.add(http.MultipartFile.fromBytes(
          'photo',
          photoBytes,
          filename: 'photo.jpg',
        ));
      }

      final streamedResponse = await request.send().timeout(const Duration(minutes: 2));
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        print('=== API RESPONSE: VERIFY DOCUMENT FRONT ===');
        print('Status Code: ${response.statusCode}');
        print('Response Data: $responseData');
        print('=====================================');
        return responseData;
      } else {
        print('=== API ERROR: VERIFY DOCUMENT FRONT ===');
        print('Status Code: ${response.statusCode}');
        print('Error Body: ${response.body}');
        print('=====================================');
        throw Exception('Failed to verify document front: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error verifying document front: $e');
    }
  }

  @override
  Future<Map<String, dynamic>> verifyDocumentBack(String sessionId, Map<String, dynamic> verificationData) async {
    try {
      // Create multipart request for form-data
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$_baseAppUrl/verify/back/$sessionId'),
      );

      // Add headers including Accept-Language
      request.headers.addAll(getMultipartHeaders());

      // Add photo file
      if (verificationData['photo'] is File) {
        final photoFile = verificationData['photo'] as File;
        final photoStream = http.ByteStream(photoFile.openRead());
        final photoLength = await photoFile.length();
        
        request.files.add(http.MultipartFile(
          'photo',
          photoStream,
          photoLength,
          filename: photoFile.path.split('/').last,
        ));
      } else if (verificationData['photo'] is String) {
        // Handle base64 string
        final photoBytes = base64Decode(verificationData['photo'] as String);
        request.files.add(http.MultipartFile.fromBytes(
          'photo',
          photoBytes,
          filename: 'photo.jpg',
        ));
      }

      final streamedResponse = await request.send().timeout(const Duration(minutes: 2));
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        print('=== API RESPONSE: VERIFY DOCUMENT BACK ===');
        print('Status Code: ${response.statusCode}');
        print('Response Data: $responseData');
        print('=====================================');
        return responseData;
      } else {
        print('=== API ERROR: VERIFY DOCUMENT BACK ===');
        print('Status Code: ${response.statusCode}');
        print('Error Body: ${response.body}');
        print('=====================================');
        throw Exception('Failed to verify document back: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error verifying document back: $e');
    }
  }

// video upload
  @override
  Future<Map<String, dynamic>> verifyFace(String sessionId, Map<String, dynamic> verificationData, VerificationType verificationType) async {
    try {
      // Create multipart request for form-data
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$_baseAppUrl/verify/${verificationType.value}/$sessionId'),
      );

      // Add headers including Accept-Language
      request.headers.addAll(getMultipartHeaders());

      // Add video file
      if (verificationData['video'] is File) {
        final videoFile = verificationData['video'] as File;
        final videoStream = http.ByteStream(videoFile.openRead());
        final videoLength = await videoFile.length();
        
        request.files.add(http.MultipartFile(
          'video',
          videoStream,
          videoLength,
          filename: videoFile.path.split('/').last,
        ));
      } else if (verificationData['video'] is String) {
        // Handle base64 string
        final videoBytes = base64Decode(verificationData['video'] as String);
        request.files.add(http.MultipartFile.fromBytes(
          'video',
          videoBytes,
          filename: 'video.mp4',
        ));
      }

      final streamedResponse = await request.send().timeout(const Duration(minutes: 2));
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        print('=== API RESPONSE: VERIFY FACE ===');
        print('Verification Type: ${verificationType.value}');
        print('Status Code: ${response.statusCode}');
        print('Response Data: $responseData');
        print('=====================================');
        return responseData;
      } else {
        print('=== API ERROR: VERIFY FACE ===');
        print('Verification Type: ${verificationType.value}');
        print('Status Code: ${response.statusCode}');
        print('Error Body: ${response.body}');
        print('=====================================');
        throw Exception('Failed to verify face: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error verifying face: $e');
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getCountries() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseApiUrl/countries'),
        headers: getHeaders(),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final List<dynamic> countriesJson = jsonDecode(response.body);
        return countriesJson.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to get countries: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error getting countries: $e');
    }
  }

  @override
  Future<Map<String, dynamic>> getVerificationStatus(String sessionId) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseApiUrl/verification_sessions/$sessionId'),
        headers: getHeaders(),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to get verification status: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error getting verification status: $e');
    }
  }

  @override
  Future<bool> checkCameraPermission() async {
    try {
      final result = await methodChannel.invokeMethod<bool>('checkCameraPermission');
      return result ?? false;
    } catch (e) {
      print('Error checking camera permission: $e');
      return false;
    }
  }

  @override
  Future<bool> checkStoragePermission() async {
    try {
      final result = await methodChannel.invokeMethod<bool>('checkStoragePermission');
      return result ?? false;
    } catch (e) {
      print('Error checking storage permission: $e');
      return false;
    }
  }

  @override
  Future<bool> requestCameraPermission() async {
    try {
      final result = await methodChannel.invokeMethod<bool>('requestCameraPermission');
      return result ?? false;
    } catch (e) {
      print('Error requesting camera permission: $e');
      return false;
    }
  }

  @override
  Future<bool> requestStoragePermission() async {
    try {
      final result = await methodChannel.invokeMethod<bool>('requestStoragePermission');
      return result ?? false;
    } catch (e) {
      print('Error requesting storage permission: $e');
      return false;
    }
  }

  @override
  Future<Map<String, dynamic>> verifyNfcDocument(String sessionId, Map<String, dynamic> verificationData) async {
    try {
      print('=== PREPARING NFC VERIFICATION REQUEST ===');
      print('Session ID: $sessionId');
      print('Verification Data Keys: ${verificationData.keys.toList()}');
      
      // Validate required fields
      if (!verificationData.containsKey('document_type') || 
          !verificationData.containsKey('document_country') ||
          !verificationData.containsKey('face_video') ||
          !verificationData.containsKey('document_face_image') ||
          !verificationData.containsKey('document_infos')) {
        throw ArgumentError('Missing required fields for NFC verification');
      }

      final dio = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(minutes: 2),
        sendTimeout: const Duration(minutes: 1),
      ));

      // Add bearer token if available
      if (_hasValidBearerToken) {
        dio.options.headers['Authorization'] = 'Bearer $_bearerToken';
        print('Bearer token added to request');
      } else {
        print('Warning: No bearer token available');
      }

      // Prepare face video file
      final File faceVideoFile = verificationData['face_video'] as File;
      if (!await faceVideoFile.exists()) {
        throw ArgumentError('Face video file does not exist: ${faceVideoFile.path}');
      }

      // Prepare document face image
      final String imageBase64 = verificationData['document_face_image'] as String;
      if (imageBase64.isEmpty) {
        throw ArgumentError('Document face image base64 string is empty');
      }

      // Clean and decode base64 image with better error handling
      String cleanBase64 = imageBase64
          .trim()
          .replaceAll('\n', '')
          .replaceAll('\r', '')
          .replaceAll(' ', '')
          .replaceAll('\t', '');
      
      // Remove data URL prefix if present (e.g., "data:image/jpeg;base64,")
      if (cleanBase64.contains(',')) {
        cleanBase64 = cleanBase64.split(',').last;
      }
      
      // Add padding if needed
      while (cleanBase64.length % 4 != 0) {
        cleanBase64 += '=';
      }
      
      Uint8List documentFaceImage;
      try {
        documentFaceImage = base64Decode(cleanBase64);
        print('✅ Base64 image decoded successfully. Size: ${documentFaceImage.length} bytes');
        
        // Validate that it's actually an image by checking the first few bytes
        if (documentFaceImage.length < 4) {
          throw ArgumentError('Image data too small to be valid');
        }
        
        // Check for common image format signatures
        bool isValidImage = false;
        if (documentFaceImage.length >= 2) {
          // JPEG signature: FF D8
          if (documentFaceImage[0] == 0xFF && documentFaceImage[1] == 0xD8) {
            isValidImage = true;
            print('✅ Detected JPEG format');
          }
          // PNG signature: 89 50 4E 47
          else if (documentFaceImage.length >= 4 && 
                   documentFaceImage[0] == 0x89 && 
                   documentFaceImage[1] == 0x50 && 
                   documentFaceImage[2] == 0x4E && 
                   documentFaceImage[3] == 0x47) {
            isValidImage = true;
            print('✅ Detected PNG format');
          }
        }
        
        if (!isValidImage) {
          print('⚠️ Warning: Image format signature not recognized. First bytes: ${documentFaceImage.take(8).map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}');
        }
        
      } catch (e) {
        print('❌ Failed to decode base64 image: $e');
        print('❌ Base64 string length: ${cleanBase64.length}');
        print('❌ Base64 string preview: ${cleanBase64.substring(0, cleanBase64.length > 100 ? 100 : cleanBase64.length)}...');
        throw ArgumentError('Failed to decode base64 image: $e');
      }

      // Prepare document infos
      final Map<String, dynamic> documentInfos = verificationData['document_infos'] as Map<String, dynamic>;
      final String documentType = verificationData['document_type'] as String;
      final String documentCountry = verificationData['document_country'] as String;

      // Build FormData
      final formData = FormData.fromMap({
        "face_video": await MultipartFile.fromFile(
          faceVideoFile.path,
          filename: "face_video.mp4",
          contentType: MediaType("video", "mp4"),
        ),
        "document_face_image": MultipartFile.fromBytes(
          documentFaceImage,
          filename: "face_image.jpg",
          contentType: MediaType("image", "jpeg"),
        ),
        "document_type": documentType.toLowerCase(),
        "document_country": documentCountry,
        "document_infos": MultipartFile.fromString(
          jsonEncode(documentInfos),
          contentType: MediaType("application", "json"),
        ),
      });

      final url = "$_baseAppUrl/verify/nfc/$sessionId";

      print('=== SENDING NFC VERIFICATION REQUEST ===');
      print('URL: $url');
      print('Document Type: $documentType');
      print('Document Country: $documentCountry');
      print('Face Video Size: ${await faceVideoFile.length()} bytes');
      print('Document Face Image Size: ${documentFaceImage.length} bytes');
      print('Document Face Image First 32 bytes: ${documentFaceImage.take(32).map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')}');
      print('Document Infos: ${jsonEncode(documentInfos)}');

      final response = await dio.post(url, data: formData);
      
      print('=== NFC VERIFICATION RESPONSE RECEIVED ===');
      print('Status Code: ${response.statusCode}');
      print('Response Data: ${response.data}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        print('✅ NFC verification upload success: ${response.data}');
        return response.data;
      } else {
        print('❌ NFC verification upload failed with status ${response.statusCode}');
        throw Exception('NFC verification failed with status ${response.statusCode}: ${response.data}');
      }
    } catch (e) {
      print('❌ NFC verification error: $e');
      throw Exception('Error verifying NFC document: $e');
    }
  }

  @override
  Future<bool> isNfcAvailable() async {
    try {
      final result = await methodChannel.invokeMethod<bool>('isNfcAvailable');
      return result ?? false;
    } catch (e) {
      print('Error checking NFC availability: $e');
      return false;
    }
  }

  @override
  Future<bool> isNfcEnabled() async {
    try {
      final result = await methodChannel.invokeMethod<bool>('isNfcEnabled');
      return result ?? false;
    } catch (e) {
      print('Error checking NFC enabled status: $e');
      return false;
    }
  }

  @override
  Future<Map<String, dynamic>?> readNfcDocument(String documentType) async {
    try {
      final result = await methodChannel.invokeMethod<String>('readNfcDocument', {
        'document_type': documentType,
      });
      
      if (result != null && result.isNotEmpty) {
        print('Received NFC result JSON: $result');
        final Map<String, dynamic> parsedResult = jsonDecode(result);
        return parsedResult;
      } else {
        print('NFC reading returned null or empty result');
        return null;
      }
    } catch (e) {
      print('Error reading NFC document: $e');
      rethrow;
    }
  }

  // MARK: - Verification Session Management
  
  /// Get verification session by ID
  @override
  Future<Map<String, dynamic>> getVerificationSession(String sessionId) async {
    try {
      final response = await http.get(
        Uri.parse('$_sotaidApiUrl/verification_sessions/$sessionId'),
        headers: getHeaders(),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to get verification session: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error getting verification session: $e');
    }
  }

  /// List all verification sessions
  @override
  Future<Map<String, dynamic>> listVerificationSessions({String? email, int? limit}) async {
    try {
      final queryParams = <String, String>{};
      if (email != null) queryParams['email'] = email;
      if (limit != null) queryParams['limit'] = limit.toString();

      final uri = Uri.parse('$_sotaidApiUrl/verification_sessions').replace(queryParameters: queryParams);
      
      final response = await http.get(
        uri,
        headers: getHeaders(),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to list verification sessions: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error listing verification sessions: $e');
    }
  }

  // MARK: - Customer Management
  
  /// Create a new customer
  @override
  Future<Map<String, dynamic>> createCustomer(Map<String, dynamic> customerData) async {
    try {
      final response = await http.post(
        Uri.parse('$_sotaidApiUrl/customers'),
        headers: getHeaders(),
        body: jsonEncode(customerData),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200 || response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to create customer: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error creating customer: $e');
    }
  }

  /// Update an existing customer
  @override
  Future<Map<String, dynamic>> updateCustomer(String customerId, Map<String, dynamic> customerData) async {
    try {
      final response = await http.put(
        Uri.parse('$_sotaidApiUrl/customers/$customerId'),
        headers: getHeaders(),
        body: jsonEncode(customerData),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to update customer: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error updating customer: $e');
    }
  }

  /// Get customer by ID
  @override
  Future<Map<String, dynamic>> getCustomer(String customerId) async {
    try {
      final response = await http.get(
        Uri.parse('$_sotaidApiUrl/customers/$customerId'),
        headers: getHeaders(),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to get customer: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error getting customer: $e');
    }
  }

  /// List all customers
  @override
  Future<Map<String, dynamic>> listCustomers({String? email, int? limit}) async {
    try {
      final queryParams = <String, String>{};
      if (email != null) queryParams['email'] = email;
      if (limit != null) queryParams['limit'] = limit.toString();

      final uri = Uri.parse('$_sotaidApiUrl/customers').replace(queryParameters: queryParams);
      
      final response = await http.get(
        uri,
        headers: getHeaders(),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to list customers: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error listing customers: $e');
    }
  }

  /// Delete a customer
  @override
  Future<bool> deleteCustomer(String customerId) async {
    try {
      final response = await http.delete(
        Uri.parse('$_sotaidApiUrl/customers/$customerId'),
        headers: getHeaders(),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200 || response.statusCode == 204) {
        return true;
      } else {
        throw Exception('Failed to delete customer: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error deleting customer: $e');
    }
  }
}
