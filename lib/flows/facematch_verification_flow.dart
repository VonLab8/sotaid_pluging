import 'dart:io';
import 'package:flutter/material.dart';
import '../sotaid_plugin.dart';
import 'shared/face_capture_widget.dart';
import 'shared/powered_by_widget.dart';

class FacematchVerificationFlow extends StatefulWidget {
  final Function(VerificationResponse)? onVerificationComplete;
  final Function(String)? onError;
  final File documentFile;
  final SotaIdPlugin? plugin;

  const FacematchVerificationFlow({
    Key? key,
    required this.documentFile,
    this.onVerificationComplete,
    this.onError,
    this.plugin,
  }) : super(key: key);

  @override
  State<FacematchVerificationFlow> createState() => _FacematchVerificationFlowState();
}

class _FacematchVerificationFlowState extends State<FacematchVerificationFlow> {
  late final SotaIdPlugin _plugin;
  int _page = 0; // 0 consent, 1 face, 2 result
  bool _acceptFaceRecording = false;
  bool _acceptPrivacyPolicy = false;
  bool _isLoading = false;
  String? _errorMessage;
  VerificationSession? _session;
  VerificationResponse? _finalResponse;

  @override
  void initState() {
    super.initState();
    _plugin = widget.plugin ?? SotaIdPlugin();
    // Token is expected to be provided via SotaIdPlugin.initialize() by the host app
  }

  Future<void> _createSession() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null; // Reset any previous error state
    });
    try {
      _session = await _plugin.createVerificationSession(
        verificationType: VerificationType.facematch,
        documentFile: widget.documentFile,
      );
      setState(() => _isLoading = false);
      if (_session != null) setState(() => _page = 1);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
      widget.onError?.call('Failed to create verification session: $e');
    }
  }

  void _handleVerificationResponse(VerificationResponse response) {
    setState(() {
      _finalResponse = response;
      _page = 2;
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
      body: SafeArea(bottom: true, child: _buildPage()),
    );
  }

  Widget _buildPage() {
    switch (_page) {
      case 0:
        return _buildConsent();
      case 1:
        return _buildFace();
      case 2:
        return _buildResult();
      default:
        return _buildConsent();
    }
  }

Widget _buildConsent() {
  final bottomPadding = MediaQuery.of(context).padding.bottom;

  return SafeArea(
    child: SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      physics: BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header with logos
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // SotaBoost logo
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      'S',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 10),
                // SotaID logo
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      Icons.fingerprint,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 20),

          // Title
          Text(
            'SotaBoost utilise SotaID pour vérifier votre visage',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 30),

          // Information sections (no Expanded here — will size naturally and scroll if needed)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Process description
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.camera_alt_outlined,
                    color: Colors.grey.shade400,
                    size: 20,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Pour vérifier votre visage, vous allez devoir filmer votre visage qui sera comparé avec votre document de référence.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),

              // Data Access & Privacy
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lock_outline,
                    color: Colors.grey.shade400,
                    size: 20,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'SotaBoost aura accès aux informations que vous soumettez, ainsi qu\'à votre état de vérification, et pourra utiliser vos informations dans le respect de sa politique de confidentialité.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20),

              // SotaID Verification
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.verified_outlined,
                    color: Colors.grey.shade400,
                    size: 20,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Vous allez effectuer votre vérification faciale via SotaID qui se chargera de comparer votre vidéo avec votre document de référence.',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          SizedBox(height: 24),

          // Checkboxes
          Material(
            color: Colors.transparent,
            child: Column(
              children: [
                Row(
                  children: [
                    Checkbox(
                      value: _acceptFaceRecording,
                      onChanged: (value) {
                        setState(() {
                          _acceptFaceRecording = value ?? false;
                        });
                      },
                    ),
                    Expanded(
                      child: Text(
                        'J\'accepte que mon visage soit filmé afin de vérifier à distance mon identité',
                        style: TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Checkbox(
                      value: _acceptPrivacyPolicy,
                      onChanged: (value) {
                        setState(() {
                          _acceptPrivacyPolicy = value ?? false;
                        });
                      },
                    ),
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.black,
                          ),
                          children: [
                            TextSpan(text: 'J\'ai lu et j\'accepte la '),
                            TextSpan(
                              text: 'politique de confidentialité',
                              style: TextStyle(
                                color: Colors.blue,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                            TextSpan(text: ' et les '),
                            TextSpan(
                              text: 'conditions générales d\'utilisations',
                              style: TextStyle(
                                color: Colors.blue,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(height: 30),

          // Buttons
          Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (_acceptFaceRecording && _acceptPrivacyPolicy) ? _createSession : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _isLoading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : Text('Accepter et continuer'),
                ),
              ),
              SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'Non, ne pas vérifier',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 14,
                      decoration: TextDecoration.underline,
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
    ),
  );
}

  Widget _buildFace() {
    if (_session == null) return Center(child: Text('Session manquante'));
    return FaceCaptureWidget(
      session: _session!,
      plugin: _plugin,
      onFaceCaptured: (file, response) => _handleVerificationResponse(response),
      onPrevious: () {
        // Reset session when going back to consent page
        setState(() {
          _page = 0;
          _session = null;
          _finalResponse = null;
        });
      },
      onNext: () => setState(() => _page = 2),
    );
  }

  Widget _buildResult() {
    if (_finalResponse == null) {
      return _buildError('Aucune réponse de vérification reçue');
    }
    
    final status = _finalResponse!.status;
    String title;
    Color textColor;
    // IconData? overlayIcon;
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
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Image.network(
                'https://www.sotaid.com/img/verify/reconnaissance-de-visage.png',
                width: 200,
                height: 200,
                errorBuilder: (context, error, stackTrace) => Icon(Icons.image, size: 80, color: Colors.grey.shade400),
              ),
              // if (overlayIcon != null)
              //   Positioned(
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
          Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: textColor), textAlign: TextAlign.center),
          SizedBox(height: 300),
ElevatedButton(onPressed: () => Navigator.of(context).pop(), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Text('Terminer', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)), SizedBox(width: 8)],), style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white, padding: EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),),
          SizedBox(height: 16),
          PoweredBySotaBoost(),
        ]),
      ),
    );
  }

  Widget _buildError(String message) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.error, size: 64, color: Colors.red),
            SizedBox(height: 12),
            Text('Erreur', style: Theme.of(context).textTheme.headlineSmall),
            SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
          ]),
        ),
      ),
    );
  }
}


