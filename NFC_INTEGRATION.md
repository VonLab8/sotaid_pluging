# NFC Integration for SotaID Plugin

This document describes the NFC integration feature added to the SotaID plugin for Flutter applications.

## Overview

The NFC integration allows users to verify their identity using NFC-enabled identity documents (ID cards and passports) on Android devices. This provides a more secure and convenient verification method compared to traditional camera-based document scanning.

## Features

- **NFC Document Reading**: Automatically reads identity document data using NFC
- **Platform Detection**: Only shows NFC option on Android devices with NFC support
- **Document Type Support**: Supports ID cards and passports
- **Fallback Option**: Users can still choose camera-based verification if NFC is not available
- **Face Verification**: Combines NFC document reading with face video verification

## Implementation Details

### Architecture

The NFC integration is structured as follows:

1. **Platform Interface**: `SotaidPlugingPlatform` includes NFC-related methods
2. **Method Channel**: `MethodChannelSotaidPluging` handles NFC API calls
3. **Android Implementation**: Kotlin code for NFC availability and status checks
4. **Flutter Widgets**: UI components for NFC verification flow

### Key Components

#### 1. PersonDetails Class
```dart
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
  // ... other fields
}
```

#### 2. NFC Verification Flow
- `NfcVerificationFlow`: Main widget for NFC-based verification
- `DocumentChoiceWidget`: Allows users to choose between NFC and camera
- Integration with existing `FullVerificationFlow`

#### 3. Platform Methods
- `isNfcAvailable()`: Checks if device supports NFC
- `isNfcEnabled()`: Checks if NFC is enabled
- `verifyNfcDocument()`: Sends NFC verification data to API

### API Integration

The NFC verification follows this flow:

1. **Session Creation**: Creates verification session
2. **NFC Reading**: Reads document data using NFC
3. **Face Capture**: Records face video
4. **API Call**: Sends data to `/verify/nfc/{sessionId}` endpoint

#### Request Format
```dart
RequestBody requestBody = new MultipartBody.Builder()
    .setType(MultipartBody.FORM)
    .addFormDataPart("face_video", faceVideoFile.getName(), 
        RequestBody.create(faceVideoFile, MediaType.parse("video/mp4")))
    .addFormDataPart("document_face_image", "face_image.jpg", 
        RequestBody.create(MediaType.parse("image/jpeg"), byteArray))
    .addFormDataPart("document_type", documentType)
    .addFormDataPart("document_country", countryCode)
    .addFormDataPart("document_infos", null, 
        RequestBody.create(MediaType.parse("application/json; charset=utf-8"), json))
    .build();
```

## Usage

### Basic Integration

The NFC option is automatically available for Android users with ID cards or passports:

```dart
// The plugin automatically detects NFC availability and shows appropriate options
await SotaIdPlugin().startCompleteVerification(
  context: context,
  bearerToken: 'your-bearer-token',
  onVerificationComplete: (response) {
    // Handle verification response
  },
  onError: (error) {
    // Handle errors
  },
);
```

### Manual NFC Verification

For direct NFC verification:

```dart
final plugin = SotaIdPlugin();
plugin.initialize(bearerToken: 'your-bearer-token');

// Check NFC availability
final isAvailable = await plugin.isNfcAvailable();
final isEnabled = await plugin.isNfcEnabled();

if (isAvailable && isEnabled) {
  // Read NFC document
  final documentInfo = await plugin.readNfcDocument('id_card');
  
  // Create session and verify
  final session = await plugin.createVerificationSession(
    verificationType: VerificationType.id
  );
  
  // Record face video and verify
  final faceVideo = await plugin.recordFaceVideo(context);
  final response = await plugin.verifyNfcDocument(
    session.id,
    'id_card',
    'FR',
    faceVideo!,
    documentInfo!,
  );
}
```

## User Flow

1. **Country and Document Selection**: User selects country and document type
2. **NFC Detection**: Plugin checks if NFC is available and enabled
3. **Document Choice**: If NFC is available for ID card/passport on Android, shows choice between NFC and camera
4. **NFC Reading**: If NFC is chosen, guides user to place document on NFC sensor
5. **Face Capture**: User records face video
6. **Verification**: Data is sent to API for verification
7. **Result**: User sees verification result

## Platform Support

- **Android**: Full NFC support with availability and status checks
- **iOS**: NFC option is not shown (iOS NFC limitations)
- **Web**: NFC option is not shown

## Permissions

### Android
```xml
<uses-permission android:name="android.permission.NFC" />
<uses-feature android:name="android.hardware.nfc" android:required="false" />
```

## Testing

Run the NFC integration tests:

```bash
flutter test test/nfc_integration_test.dart
```

## Dependencies

The NFC integration uses the local `nfc_reader` plugin:

```yaml
dependencies:
  nfc_reader:
    path: ./nfc_reader
```

## Security Considerations

- NFC data is encrypted during transmission
- Face video is required for verification
- Document data is validated server-side
- NFC reading is only available on supported devices

## Error Handling

The plugin handles various NFC-related errors:

- Device not supporting NFC
- NFC disabled by user
- Document reading failures
- Network errors during verification

## Future Enhancements

- Support for additional document types
- Enhanced NFC error messages
- Offline NFC reading capabilities
- Integration with additional NFC standards
