import 'dart:io';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'sotaid_pluging_method_channel.dart';
import 'sotaid_plugin.dart';

abstract class SotaidPlugingPlatform extends PlatformInterface {
  /// Constructs a SotaidPlugingPlatform.
  SotaidPlugingPlatform() : super(token: _token);

  static final Object _token = Object();

  static SotaidPlugingPlatform _instance = MethodChannelSotaidPluging();

  /// The default instance of [SotaidPlugingPlatform] to use.
  ///
  /// Defaults to [MethodChannelSotaidPluging].
  static SotaidPlugingPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [SotaidPlugingPlatform] when
  /// they register themselves.
  static set instance(SotaidPlugingPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }

  /// Generic method to invoke platform-specific functionality
  Future<dynamic> invokeMethod(String method, [Map<String, dynamic>? arguments]) {
    throw UnimplementedError('invokeMethod() has not been implemented.');
  }

  /// Initialize the plugin with configuration options and bearer token
  void initialize({bool sandboxMode = true, String? bearerToken, String livenessDetectionType = 'active'}) {
    throw UnimplementedError('initialize() has not been implemented.');
  }

  /// Create a new verification session
  Future<Map<String, dynamic>> createVerificationSession(Map<String, dynamic> sessionData, {File? documentFile}) {
    throw UnimplementedError('createVerificationSession() has not been implemented.');
  }

  /// Verify document front (recto)
  Future<Map<String, dynamic>> verifyDocumentFront(String sessionId, Map<String, dynamic> verificationData) {
    throw UnimplementedError('verifyDocumentFront() has not been implemented.');
  }

  /// Verify document back (verso)
  Future<Map<String, dynamic>> verifyDocumentBack(String sessionId, Map<String, dynamic> verificationData) {
    throw UnimplementedError('verifyDocumentBack() has not been implemented.');
  }

  /// Verify face
  Future<Map<String, dynamic>> verifyFace(String sessionId, Map<String, dynamic> verificationData, VerificationType verificationType) {
    throw UnimplementedError('verifyFace() has not been implemented.');
  }

  /// Verify NFC document
  Future<Map<String, dynamic>> verifyNfcDocument(String sessionId, Map<String, dynamic> verificationData) {
    throw UnimplementedError('verifyNfcDocument() has not been implemented.');
  }

  /// Get available countries
  Future<List<Map<String, dynamic>>> getCountries() {
    throw UnimplementedError('getCountries() has not been implemented.');
  }

  /// Get verification session status
  Future<Map<String, dynamic>> getVerificationStatus(String sessionId) {
    throw UnimplementedError('getVerificationStatus() has not been implemented.');
  }

  /// Check camera permission
  Future<bool> checkCameraPermission() {
    throw UnimplementedError('checkCameraPermission() has not been implemented.');
  }

  /// Check storage permission
  Future<bool> checkStoragePermission() {
    throw UnimplementedError('checkStoragePermission() has not been implemented.');
  }

  /// Request camera permission
  Future<bool> requestCameraPermission() {
    throw UnimplementedError('requestCameraPermission() has not been implemented.');
  }

  /// Request storage permission
  Future<bool> requestStoragePermission() {
    throw UnimplementedError('requestStoragePermission() has not been implemented.');
  }

  /// Check if NFC is available on the device
  Future<bool> isNfcAvailable() {
    throw UnimplementedError('isNfcAvailable() has not been implemented.');
  }

  /// Check if NFC is enabled on the device
  Future<bool> isNfcEnabled() {
    throw UnimplementedError('isNfcEnabled() has not been implemented.');
  }

  /// Read NFC document
  Future<Map<String, dynamic>?> readNfcDocument(String documentType) {
    throw UnimplementedError('readNfcDocument() has not been implemented.');
  }

  // MARK: - Verification Session Management
  
  /// Get verification session by ID
  Future<Map<String, dynamic>> getVerificationSession(String sessionId) {
    throw UnimplementedError('getVerificationSession() has not been implemented.');
  }

  /// List all verification sessions
  Future<Map<String, dynamic>> listVerificationSessions({String? email, int? limit}) {
    throw UnimplementedError('listVerificationSessions() has not been implemented.');
  }

  // MARK: - Customer Management
  
  /// Create a new customer
  Future<Map<String, dynamic>> createCustomer(Map<String, dynamic> customerData) {
    throw UnimplementedError('createCustomer() has not been implemented.');
  }

  /// Update an existing customer
  Future<Map<String, dynamic>> updateCustomer(String customerId, Map<String, dynamic> customerData) {
    throw UnimplementedError('updateCustomer() has not been implemented.');
  }

  /// Get customer by ID
  Future<Map<String, dynamic>> getCustomer(String customerId) {
    throw UnimplementedError('getCustomer() has not been implemented.');
  }

  /// List all customers
  Future<Map<String, dynamic>> listCustomers({String? email, int? limit}) {
    throw UnimplementedError('listCustomers() has not been implemented.');
  }

  /// Delete a customer
  Future<bool> deleteCustomer(String customerId) {
    throw UnimplementedError('deleteCustomer() has not been implemented.');
  }
}
