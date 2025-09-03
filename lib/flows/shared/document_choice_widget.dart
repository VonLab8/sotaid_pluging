import 'package:flutter/material.dart';
import '../../sotaid_plugin.dart';
import '../nfc_verification_flow.dart';
import '../full_verification_flow.dart';
import 'powered_by_widget.dart';

class DocumentChoiceWidget extends StatefulWidget {
  final String documentType;
  final String countryCode;
  final String countryName;
  final SotaIdPlugin plugin;
  final Function(VerificationResponse)? onVerificationComplete;
  final Function(String)? onError;

  const DocumentChoiceWidget({
    Key? key,
    required this.documentType,
    required this.countryCode,
    required this.countryName,
    required this.plugin,
    this.onVerificationComplete,
    this.onError,
  }) : super(key: key);

  @override
  State<DocumentChoiceWidget> createState() => _DocumentChoiceWidgetState();
}

class _DocumentChoiceWidgetState extends State<DocumentChoiceWidget> {
  late final SotaIdPlugin _plugin;
  bool _isLoading = false;
  bool _nfcAvailable = false;
  bool _nfcEnabled = false;

  @override
  void initState() {
    super.initState();
    _plugin = widget.plugin;
    _checkNfcAvailability();
  }

  Future<void> _checkNfcAvailability() async {
    setState(() => _isLoading = true);
    try {
      print('🔍 Checking NFC availability...');
      
      // Log NFC check attempt
      print('📱 Checking NFC availability for document: ${widget.documentType}');
      print('🌍 Country: ${widget.countryCode} (${widget.countryName})');
      
      final available = await _plugin.isNfcAvailable();
      print('📱 NFC Available: $available');
      final enabled = await _plugin.isNfcEnabled();
      print('🔓 NFC Enabled: $enabled');
      
      setState(() {
        _nfcAvailable = available;
        _nfcEnabled = enabled;
        _isLoading = false;
      });
      
      print('✅ NFC Status - Available: $_nfcAvailable, Enabled: $_nfcEnabled');
      
      // Log NFC status for debugging
      if (!available || !enabled) {
        print('⚠️ NFC not available or not enabled - this may cause issues');
        print('   Available: $available, Enabled: $enabled');
      }
      
    } catch (e, stackTrace) {
      print('❌ Error checking NFC availability: $e');
      print('Stack trace: $stackTrace');
      
      // Log the error for crash analysis
      try {
        // Import the crash logger if available
        // await CrashLogger.logError(
        //   'NFC Availability Check Failed',
        //   context: 'Document Choice Widget',
        //   additionalData: {
        //     'documentType': widget.documentType,
        //     'countryCode': widget.countryCode,
        //     'countryName': widget.countryName,
        //     'error': e.toString(),
        //     'stackTrace': stackTrace.toString(),
        //   },
        // );
      } catch (logError) {
        print('Failed to log NFC error: $logError');
      }
      
      setState(() {
        _nfcAvailable = false;
        _nfcEnabled = false;
        _isLoading = false;
      });
    }
  }

  void _startNfcVerification() {
    try {
      print('🚀 Starting NFC verification...');
      print('📄 Document Type: ${widget.documentType}');
      print('🌍 Country: ${widget.countryCode} (${widget.countryName})');
      print('🔓 NFC Status - Available: $_nfcAvailable, Enabled: $_nfcEnabled');
      
      // Log to crash logger
      try {
        // await CrashLogger.logError(
        //   'Starting NFC Verification',
        //   context: 'Document Choice Widget',
        //   additionalData: {
        //     'documentType': widget.documentType,
        //     'countryCode': widget.countryCode,
        //     'countryName': widget.countryName,
        //     'nfcAvailable': _nfcAvailable,
        //     'nfcEnabled': _nfcEnabled,
        //     'platform': Theme.of(context).platform.toString(),
        //   },
        // );
      } catch (logError) {
        print('Failed to log to crash logger: $logError');
      }
      
      if (!_nfcAvailable) {
        print('❌ NFC not available - showing error');
        _showNfcError('NFC n\'est pas disponible sur cet appareil');
        return;
      }
      
      if (!_nfcEnabled) {
        print('❌ NFC not enabled - showing error');
        _showNfcError('NFC n\'est pas activé. Veuillez l\'activer dans les paramètres.');
        return;
      }
      
      print('✅ NFC verification starting - navigating to NfcVerificationFlow');
      
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => NfcVerificationFlow(
            documentType: widget.documentType,
            countryCode: widget.countryCode,
            countryName: widget.countryName,
            plugin: _plugin, // Pass the plugin instance that already has the token
            onVerificationComplete: widget.onVerificationComplete,
            onError: widget.onError,
          ),
        ),
      );
      
      print('✅ Navigation to NfcVerificationFlow completed');
      
    } catch (e, stackTrace) {
      print('❌ Error starting NFC verification: $e');
      print('Stack trace: $stackTrace');
      
      // Log crash
      try {
        // await CrashLogger.logCrash(
        //   e.toString(),
        //   context: 'NFC Verification Start',
        //   stackTrace: stackTrace,
        // );
      } catch (logError) {
        print('Failed to log crash: $logError');
      }
      
      _showNfcError('Erreur lors du démarrage de la vérification NFC: $e');
    }
  }
  
  void _showNfcError(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red),
            SizedBox(width: 8),
            Text('Erreur NFC'),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  void _startCameraVerification() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => FullVerificationFlow(
          plugin: _plugin,
          onVerificationComplete: widget.onVerificationComplete,
          onError: widget.onError,
          initialDocumentType: widget.documentType,
          initialCountryCode: widget.countryCode,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: true,
        child: Padding(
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
                          'Méthode de vérification',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Choisissez comment vérifier votre document',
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
              
              SizedBox(height: 40),
              
              // Document Info
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Icon(
                      _getDocumentIcon(widget.documentType),
                      size: 32,
                      color: Colors.blue,
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _getDocumentDisplayName(widget.documentType),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            widget.countryName,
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
              ),
              
              SizedBox(height: 40),
              
              // Choice Options
              Expanded(
                child: Column(
                  children: [
                    // NFC Option
                    if (_nfcAvailable && _nfcEnabled) ...[
                      _buildChoiceCard(
                        icon: Icons.nfc,
                        title: 'Lecture NFC',
                        subtitle: 'Scannez votre document avec NFC',
                        description: 'Plus rapide et sécurisé',
                        color: Colors.blue,
                        onTap: _startNfcVerification,
                      ),
                      SizedBox(height: 16),
                    ] else if (Theme.of(context).platform == TargetPlatform.android) ...[
                      // Show NFC option with warning if on Android but checks failed
                      _buildChoiceCard(
                        icon: Icons.nfc,
                        title: 'Lecture NFC',
                        subtitle: 'Scannez votre document avec NFC',
                        description: 'Plus rapide et sécurisé (NFC non détecté)',
                        color: Colors.orange,
                        onTap: _startNfcVerification,
                      ),
                      SizedBox(height: 16),
                    ],
                    
                    // Camera Option
                    _buildChoiceCard(
                      icon: Icons.camera_alt,
                      title: 'Photo du document',
                      subtitle: 'Prenez une photo de votre document',
                      description: 'Méthode traditionnelle',
                      color: Colors.green,
                      onTap: _startCameraVerification,
                    ),
                  ],
                ),
              ),
              
              // NFC Status Info
              if (_nfcAvailable && !_nfcEnabled) ...[
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Colors.orange.shade700,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'NFC désactivé. Activez NFC dans les paramètres pour utiliser cette option.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.orange.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 16),
              ],
              
              PoweredBySotaBoost(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChoiceCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required String description,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: color,
                size: 28,
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              color: Colors.grey.shade400,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  String _getDocumentDisplayName(String documentType) {
    switch (documentType.toLowerCase()) {
      case 'passport':
        return 'Passeport';
      case 'id_card':
      case 'national_id':
        return 'Carte d\'identité nationale';
      case 'driving_license':
        return 'Permis de conduire';
      case 'residence_permit':
        return 'Titre de séjour';
      default:
        return documentType.toUpperCase();
    }
  }

  IconData _getDocumentIcon(String documentType) {
    switch (documentType.toLowerCase()) {
      case 'passport':
        return Icons.flight_takeoff;
      case 'id_card':
      case 'national_id':
        return Icons.credit_card;
      case 'driving_license':
        return Icons.directions_car;
      case 'residence_permit':
        return Icons.home;
      default:
        return Icons.description;
    }
  }
}
