import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../sotaid_plugin.dart';
import 'shared/nfc_face_capture_widget.dart';
import 'shared/powered_by_widget.dart';
import 'shared/error_handler.dart';

class NfcVerificationFlow extends StatefulWidget {
  final Function(VerificationResponse)? onVerificationComplete;
  final Function(String)? onError;
  final SotaIdPlugin plugin;
  final String documentType;
  final String countryCode;
  final String countryName;

  const NfcVerificationFlow({
    Key? key,
    this.onVerificationComplete,
    this.onError,
    required this.plugin,
    required this.documentType,
    required this.countryCode,
    required this.countryName,
  }) : super(key: key);

  @override
  State<NfcVerificationFlow> createState() => _NfcVerificationFlowState();
}

class _NfcVerificationFlowState extends State<NfcVerificationFlow> {
  late final SotaIdPlugin _plugin;
  
  int _page = 0; // 0: NFC reading, 1: Document info, 2: Face capture, 3: Result
  bool _isLoading = false;
  String? _errorMessage;
  
  VerificationSession? _session;
  PersonDetails? _documentInfo;
  VerificationResponse? _finalResponse;
  Uint8List? _documentFaceImage;

  @override
  void initState() {
    super.initState();
    _plugin = widget.plugin;
    _createSessionAndProceed();
  }

  Future<void> _createSessionAndProceed() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null; // Reset any previous error state
    });
    try {
      _session = await _plugin.createVerificationSession(verificationType: VerificationType.id);
      setState(() => _isLoading = false);
      if (_session != null) {
        _readNfcDocument();
      }
    } catch (e, stackTrace) {
      print('❌ Error creating verification session: $e');
      print('Stack trace: $stackTrace');
      
      setState(() {
        _isLoading = false;
        _errorMessage = ErrorHandler.getUserFriendlyErrorMessage(e);
      });
      widget.onError?.call(ErrorHandler.getUserFriendlyErrorMessage(e));
    }
  }

  Future<void> _readNfcDocument() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null; // Reset any previous error state
    });
    try {
      print('🔍 Starting NFC document reading...');
      print('📄 Document Type: ${widget.documentType}');
      print('🌍 Country: ${widget.countryCode} (${widget.countryName})');
      
      // Log to crash logger
      try {
      } catch (logError) {
        print('Failed to log to crash logger: $logError');
      }
      
      print('📞 Calling _plugin.readNfcDocument(${widget.documentType})');
      
      // The nfc_reader plugin will handle the MRZ scanning and NFC reading flow
      // It will show native Android activities for the user to interact with
      _documentInfo = await _plugin.readNfcDocument(widget.documentType);
      
      print('✅ NFC document reading completed');
      print('📄 Document info received: ${_documentInfo != null}');
      
      setState(() => _isLoading = false);
      
      if (_documentInfo != null) {
        print('✅ NFC document read successfully: ${_documentInfo!.toMap()}');
        
        // Debug base64 data
        if (_documentInfo!.faceImageBase64 != null) {
          print('Face image base64 available: ${_documentInfo!.faceImageBase64!.isNotEmpty}');
          print('Face image base64 length: ${_documentInfo!.faceImageBase64!.length}');
          print('Face image base64 starts with: ${_documentInfo!.faceImageBase64!.substring(0, _documentInfo!.faceImageBase64!.length > 50 ? 50 : _documentInfo!.faceImageBase64!.length)}');
          print('Face image base64 ends with: ${_documentInfo!.faceImageBase64!.substring(_documentInfo!.faceImageBase64!.length > 50 ? _documentInfo!.faceImageBase64!.length - 50 : 0)}');
        } else {
          print('No face image base64 data');
        }
        
        // Extract face image from base64 if available
        String? imageBase64;
        
        // Try face image first, then portrait image as fallback
        if (_documentInfo!.faceImageBase64 != null && _documentInfo!.faceImageBase64!.isNotEmpty) {
          imageBase64 = _documentInfo!.faceImageBase64;
          print('Using face image base64');
        } else if (_documentInfo!.portraitImageBase64 != null && _documentInfo!.portraitImageBase64!.isNotEmpty) {
          imageBase64 = _documentInfo!.portraitImageBase64;
          print('Using portrait image base64 as fallback');
        }
        
        if (imageBase64 != null) {
          try {
            // Clean the base64 string - remove any whitespace, newlines, and other invalid characters
            String cleanBase64 = imageBase64
                .trim()
                .replaceAll('\n', '')  // Remove newlines
                .replaceAll('\r', '')  // Remove carriage returns
                .replaceAll(' ', '')   // Remove spaces
                .replaceAll('\t', ''); // Remove tabs
            
            // Check if the base64 string is valid
            if (cleanBase64.isNotEmpty) {
              // Add padding if needed
              while (cleanBase64.length % 4 != 0) {
                cleanBase64 += '=';
              }
              
              print('Attempting to decode base64 image, length: ${cleanBase64.length}');
              print('Clean base64 starts with: ${cleanBase64.substring(0, cleanBase64.length > 50 ? 50 : cleanBase64.length)}');
              print('Clean base64 ends with: ${cleanBase64.substring(cleanBase64.length > 50 ? cleanBase64.length - 50 : 0)}');
              
              _documentFaceImage = base64Decode(cleanBase64);
              print('Successfully decoded face image, size: ${_documentFaceImage!.length} bytes');
            } else {
              print('Empty base64 string after cleaning');
            }
          } catch (e) {
            print('Error decoding face image: $e');
            print('Base64 string preview: ${imageBase64.substring(0, imageBase64.length > 100 ? 100 : imageBase64.length)}...');
          }
        } else {
          print('No face or portrait image base64 data available');
        }
        
        print('Setting page to 1 (Document Info) after successful NFC reading');
        setState(() => _page = 1); // Go to document info page
      } else {
        print('NFC reading failed - _documentInfo is null');
        setState(() {
          _errorMessage = 'Failed to read NFC document. Please try again.';
        });
        widget.onError?.call('Failed to read NFC document');
      }
    } catch (e, stackTrace) {
      print('❌ Exception during NFC reading: $e');
      print('Stack trace: $stackTrace');
      
      // Log detailed error information
      print('🔍 NFC Error Details:');
      print('  - Document Type: ${widget.documentType}');
      print('  - Country Code: ${widget.countryCode}');
      print('  - Country Name: ${widget.countryName}');
      print('  - Error: $e');
      print('  - Stack Trace: $stackTrace');
      
      setState(() {
        _isLoading = false;
        _errorMessage = ErrorHandler.getUserFriendlyErrorMessage(e);
      });
      widget.onError?.call(ErrorHandler.getUserFriendlyErrorMessage(e));
    }
  }


  void _handleVerificationResponse(VerificationResponse response) {
    setState(() {
      _finalResponse = response;
      _page = 3;
    });
    
    // Call onVerificationComplete for all terminal statuses so the plugin
    // can handle storing pending sessions and other side effects uniformly.
    if (response.status == 'verified') {
      Navigator.of(context).pop();
    }
    widget.onVerificationComplete?.call(response);
  }



  @override
  Widget build(BuildContext context) {
    if (_errorMessage != null) {
      return _buildError(_errorMessage!);
    }
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: true,
        child: _buildPage(),
      ),
    );
  }

  Widget _buildPage() {
    print('Building page: $_page');
    switch (_page) {
      case 0:
        print('Building NFC Reading page');
        return _buildNfcReading();
      case 1:
        print('Building Document Info page');
        return _buildDocumentInfo();
      case 2:
        print('Building Face Capture page');
        return _buildFaceCapture();
      case 3:
        print('Building Result page');
        return _buildResult();
      default:
        print('Building default NFC Reading page');
        return _buildNfcReading();
    }
  }

  Widget _buildNfcReading() {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).padding.bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Row(
            children: [
              IconButton(
                icon: Icon(Icons.arrow_back, color: Colors.black),
                onPressed: () => Navigator.of(context).pop(),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lecture NFC',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Placez votre document sur le capteur NFC',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          SizedBox(height: 4),
          
          // NFC Icon and Instructions
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 120,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.blue.shade200, width: 2),
                  ),
                  child: Icon(
                    Icons.nfc,
                    size: 40,
                    color: Colors.blue,
                  ),
                ),
                SizedBox(height: 20),
                if (_isLoading) ...[
                  SizedBox(height: 8),
                  SizedBox(
                    height: 48,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 1.5),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Lecture en cours...'
                        ),
                      ],
                    ),
                  ),
                ],
                Text(
                  'Lecture NFC',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                SizedBox(height: 16),
                Text(
                  '${widget.documentType.toUpperCase()} - ${widget.countryName}',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey.shade600,
                  ),
                ),
                SizedBox(height: 16),
                Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Colors.blue.shade700,
                        size: 24,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Instructions',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade700,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        '1. Vous allez d\'abord scanner la zone MRZ de votre document\n'
                        '2. Ensuite, placez votre document sur le capteur NFC\n'
                        '3. Ne déplacez ni le document ni le téléphone pendant la lecture',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.blue.shade700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 30),
                if (_documentInfo != null) ...[
                  _buildInfoRow('Nom', '${_documentInfo!.surname ?? ''} ${_documentInfo!.name ?? ''}'),
                  _buildInfoRow('Numéro', _documentInfo!.documentNumber ?? ''),
                  _buildInfoRow('Date de naissance', _documentInfo!.dateOfBirth ?? ''),
                  _buildInfoRow('Date d\'expiration', _documentInfo!.dateOfExpiry ?? ''),
                ],
              ],
            ),
          ),
          
          if (_documentInfo == null && !_isLoading) ...[
            // Continue Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  'Continuer',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            SizedBox(height: 12),
            // Retry Button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => _readNfcDocument(),
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
                child: Text(
                  'Réessayer',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade700,
                  ),
                ),
              ),
            ),
            SizedBox(height: 16),
          ],
          PoweredBySotaBoost(),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade700,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                color: Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentInfo() {
    if (_documentInfo == null) {
      return _buildError('Aucune information de document disponible');
    }
    
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).padding.bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Row(
            children: [
              IconButton(
                icon: Icon(Icons.arrow_back, color: Colors.black),
                onPressed: () => setState(() => _page = 0),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Informations du document',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          SizedBox(height: 12),
                  
          // Document information
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Document face image
                  if (_documentFaceImage != null) ...[
                    _buildFaceImageSection(),
                    SizedBox(height: 12),
                  ],
                  _buildInfoSection('Informations personnelles', [
                    _buildInfoRow('Nom', '${_documentInfo!.surname ?? ''} ${_documentInfo!.name ?? ''}'),
                    _buildInfoRow('Numéro personnel', _documentInfo!.personalNumber ?? ''),
                    _buildInfoRow('Genre', _documentInfo!.gender ?? ''),
                    _buildInfoRow('Date de naissance', _documentInfo!.dateOfBirth ?? ''),
                  ]),
                  
                  SizedBox(height: 12),
                  
                  _buildInfoSection('Informations du document', [
                    _buildInfoRow('Numéro de document', _documentInfo!.documentNumber ?? ''),
                    _buildInfoRow('Type de document', _documentInfo!.documentType ?? ''),
                    _buildInfoRow('Pays', _documentInfo!.documentCountry ?? ''),
                    _buildInfoRow('Nationalité', _documentInfo!.nationality ?? ''),
                    _buildInfoRow('Autorité émettrice', _documentInfo!.issuerAuthority ?? ''),
                    _buildInfoRow('Date d\'expiration', _documentInfo!.dateOfExpiry ?? ''),
                  ]),
                ],
              ),
            ),
          ),
          
          // Action buttons
          Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => setState(() => _page = 2),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    'Continuer vers la capture faciale',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => setState(() => _page = 0),
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    side: BorderSide(color: Colors.grey.shade300),
                  ),
                  child: Text(
                    'Relire le document',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 16),
              PoweredBySotaBoost(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFaceImageSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Photo du document',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        SizedBox(height: 12),
        Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            children: [
              if (_documentFaceImage != null)
                Container(
                  width: 120,
                  height: 150,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      _documentFaceImage!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        print('Error displaying face image: $error');
                        return Container(
                          width: 120,
                          height: 150,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.error_outline,
                                size: 32,
                                color: Colors.grey.shade400,
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Erreur d\'image',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                )
              else
                Container(
                  width: 120,
                  height: 150,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.person,
                        size: 48,
                        color: Colors.grey.shade400,
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Aucune photo',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        SizedBox(height: 12),
        Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            children: children,
          ),
        ),
      ],
    );
  }

  Widget _buildFaceCapture() {
    if (_session == null) {
      return Center(child: Text('Session manquante'));
    }
    
    return NfcFaceCaptureWidget(
      session: _session!,
      plugin: _plugin,
      documentInfo: _documentInfo!,
      documentType: widget.documentType,
      countryCode: widget.countryCode,
      onFaceCaptured: (file, response) {
        // Only handle successful responses here
        if (response.status == 'verified' || response.status == 'requires_manual_verification' || response.status == 'failed') {
          _handleVerificationResponse(response);
        }
        // For bad responses, let the video preview handle them
      },
      onPrevious: () => setState(() => _page = 1),
      onNext: () {
        // The NFC face capture widget handles verification directly
      },
    );
  }

  Widget _buildResult() {
    if (_finalResponse == null) {
      return _buildError('Aucune réponse de vérification reçue');
    }
    
    final status = _finalResponse!.status;
    String title;
    Color textColor;
    IconData overlayIcon;
    Color overlayColor;
    
    switch (status) {
      case 'verified':
        title = 'Identité vérifiée avec succès';
        textColor = Colors.green;
        overlayIcon = Icons.check_circle;
        overlayColor = Colors.green;
        break;
      case 'failed':
        title = 'Échec de la vérification';
        textColor = Colors.red;
        overlayIcon = Icons.cancel;
        overlayColor = Colors.red;
        break;
      case 'requires_manual_verification':
        title = 'Vérification en cours';
        textColor = Colors.black;
        overlayIcon = Icons.schedule;
        overlayColor = Colors.transparent;
        break;
      default:
        title = 'Statut de vérification';
        textColor = Colors.blue;
        overlayIcon = Icons.info;
        overlayColor = Colors.blue;
    }
    
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).padding.bottom),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Image.network(
                  'https://www.sotaid.com/img/verify/reconnaissance-de-visage.png',
                  width: 200,
                  height: 200,
                  errorBuilder: (context, error, stackTrace) => Icon(Icons.image, size: 80, color: Colors.grey.shade400),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  left: 0,
                  child: Container(
                    padding: EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      overlayIcon,
                      size: 20,
                      color: overlayColor,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 20),
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 300),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Terminer',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  SizedBox(width: 8),
                ],
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            SizedBox(height: 16),
            PoweredBySotaBoost(),
          ],
        ),
      ),
    );
  }

  Widget _buildError(String message) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error, size: 64, color: Colors.red),
              SizedBox(height: 12),
              Text('Erreur', style: Theme.of(context).textTheme.headlineSmall),
              SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _errorMessage = null;
                  });
                  _createSessionAndProceed();
                },
                child: Text('Réessayer'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
