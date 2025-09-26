// You have generated a new plugin project without specifying the `--platforms`
// flag. A plugin project with no platform support was generated. To add a
// platform, run `flutter create -t plugin --platforms <platforms> .` under the
// same directory. You can also find a detailed instruction on how to add
// platforms in the `pubspec.yaml` at
// https://flutter.dev/to/pubspec-plugin-platforms.

import 'dart:io';
import 'sotaid_pluging_platform_interface.dart';
import 'sotaid_pluging_method_channel.dart';
import 'sotaid_plugin.dart';
export 'flows/flows.dart';

class SotaidPluging {
  Future<String?> getPlatformVersion() {
    return SotaidPlugingPlatform.instance.getPlatformVersion();
  }

  /// Initialize the plugin with configuration options and bearer token
  void initialize({bool sandboxMode = true, String? bearerToken, String livenessDetectionType = 'active'}) {
    SotaidPlugingPlatform.instance.initialize(sandboxMode: sandboxMode, bearerToken: bearerToken, livenessDetectionType: livenessDetectionType);
  }
  
  /// Get current liveness detection type
  String get livenessDetectionType => (SotaidPlugingPlatform.instance as MethodChannelSotaidPluging).livenessDetectionType;

  /// Create a new verification session
  Future<Map<String, dynamic>> createVerificationSession(Map<String, dynamic> sessionData, {File? documentFile}) {
    return SotaidPlugingPlatform.instance.createVerificationSession(sessionData, documentFile: documentFile);
  }

  /// Verify document front (recto)
  Future<Map<String, dynamic>> verifyDocumentFront(String sessionId, Map<String, dynamic> verificationData) {
    return SotaidPlugingPlatform.instance.verifyDocumentFront(sessionId, verificationData);
  }

  /// Verify document back (verso)
  Future<Map<String, dynamic>> verifyDocumentBack(String sessionId, Map<String, dynamic> verificationData) {
    return SotaidPlugingPlatform.instance.verifyDocumentBack(sessionId, verificationData);
  }

  /// Verify face
  Future<Map<String, dynamic>> verifyFace(String sessionId, Map<String, dynamic> verificationData, VerificationType verificationType) {
    return SotaidPlugingPlatform.instance.verifyFace(sessionId, verificationData, verificationType);
  }

  /// Get available countries
  Future<List<Map<String, dynamic>>> getCountries() {
    return SotaidPlugingPlatform.instance.getCountries();
  }

  /// Get verification session status
  Future<Map<String, dynamic>> getVerificationStatus(String sessionId) {
    return SotaidPlugingPlatform.instance.getVerificationStatus(sessionId);
  }

  /// Check camera permission
  Future<bool> checkCameraPermission() {
    return SotaidPlugingPlatform.instance.checkCameraPermission();
  }

  /// Check storage permission
  Future<bool> checkStoragePermission() {
    return SotaidPlugingPlatform.instance.checkStoragePermission();
  }

  /// Request camera permission
  Future<bool> requestCameraPermission() {
    return SotaidPlugingPlatform.instance.requestCameraPermission();
  }

  /// Request storage permission
  Future<bool> requestStoragePermission() {
    return SotaidPlugingPlatform.instance.requestStoragePermission();
  }

  /// Check if NFC is available on the device
  Future<bool> isNfcAvailable() {
    return SotaidPlugingPlatform.instance.isNfcAvailable();
  }

  /// Check if NFC is enabled on the device
  Future<bool> isNfcEnabled() {
    return SotaidPlugingPlatform.instance.isNfcEnabled();
  }

  /// Read NFC document
  Future<Map<String, dynamic>?> readNfcDocument(String documentType) {
    return SotaidPlugingPlatform.instance.readNfcDocument(documentType);
  }

  /// Verify NFC document
  Future<Map<String, dynamic>> verifyNfcDocument(String sessionId, Map<String, dynamic> verificationData) {
    return SotaidPlugingPlatform.instance.verifyNfcDocument(sessionId, verificationData);
  }

  // MARK: - Verification Session Management
  
  /// Get verification session by ID
  Future<Map<String, dynamic>> getVerificationSession(String sessionId) {
    return SotaidPlugingPlatform.instance.getVerificationSession(sessionId);
  }

  /// List all verification sessions
  Future<Map<String, dynamic>> listVerificationSessions({String? email, int? limit}) {
    return SotaidPlugingPlatform.instance.listVerificationSessions(email: email, limit: limit);
  }

  // MARK: - Customer Management
  
  /// Create a new customer
  Future<Map<String, dynamic>> createCustomer(Map<String, dynamic> customerData) {
    return SotaidPlugingPlatform.instance.createCustomer(customerData);
  }

  /// Update an existing customer
  Future<Map<String, dynamic>> updateCustomer(String customerId, Map<String, dynamic> customerData) {
    return SotaidPlugingPlatform.instance.updateCustomer(customerId, customerData);
  }

  /// Get customer by ID
  Future<Map<String, dynamic>> getCustomer(String customerId) {
    return SotaidPlugingPlatform.instance.getCustomer(customerId);
  }

  /// List all customers
  Future<Map<String, dynamic>> listCustomers({String? email, int? limit}) {
    return SotaidPlugingPlatform.instance.listCustomers(email: email, limit: limit);
  }

  /// Delete a customer
  Future<bool> deleteCustomer(String customerId) {
    return SotaidPlugingPlatform.instance.deleteCustomer(customerId);
  }
}
