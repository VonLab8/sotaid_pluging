import 'dart:io';
import 'package:flutter/material.dart';
import '../../sotaid_plugin.dart';
import 'powered_by_widget.dart';
import 'error_handler.dart';

class ImagePreviewScreen extends StatefulWidget {
  final File imageFile;
  final VoidCallback onRetake;
  final VoidCallback onConfirm;
  final SotaIdPlugin? plugin;
  final VerificationSession? session;
  final String? documentType;
  final String? countryCode;
  final String documentSide;
  final Function(VerificationResponse)? onVerificationComplete;
  final Function(String)? onError;

  const ImagePreviewScreen({
    Key? key,
    required this.imageFile,
    required this.onRetake,
    required this.onConfirm,
    this.plugin,
    this.session,
    this.documentType,
    this.countryCode,
    required this.documentSide,
    this.onVerificationComplete,
    this.onError,
  }) : super(key: key);

  @override
  _ImagePreviewScreenState createState() => _ImagePreviewScreenState();
}

class _ImagePreviewScreenState extends State<ImagePreviewScreen> {
  bool _isVerifying = false;
  String? _errorMessage;

  Future<void> _handleContinue() async {
    if (widget.plugin == null || widget.session == null) {
      setState(() {
        _errorMessage = 'Plugin ou session non disponible';
      });
      return;
    }

    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    try {
      VerificationResponse response;
      if (widget.documentSide == 'front') {
        if (widget.documentType == null || widget.countryCode == null) {
          throw Exception('Document type and country code are required for front verification');
        }
        response = await widget.plugin!.verifyFront(
          widget.session!.id,
          widget.documentType!,
          widget.countryCode!,
          widget.imageFile,
        );
      } else {
        response = await widget.plugin!.verifyBack(
          widget.session!.id,
          widget.imageFile,
        );
      }

      setState(() {
        _isVerifying = false;
      });

      if (response.status == 'requires_back' || response.status == 'requires_face') {
        Navigator.of(context).pop(response);
      } else {
        final specificMessage = _parseDocumentError(response);
        setState(() {
          _errorMessage = specificMessage ?? 'Il semblerait que la capture prise n\'est pas de bonne qualité.';
        });
      }
    } catch (e) {
      setState(() {
        _isVerifying = false;
        _errorMessage = ErrorHandler.getUserFriendlyErrorMessage(e);
      });
    }
  }

  String? _parseDocumentError(VerificationResponse response) {
    final errors = response.errors;
    if (errors == null) return null;
    
    // Simply return the first error message found
    for (final error in errors.values) {
      if (error != null && error.toString().isNotEmpty) {
        return error.toString();
      }
    }
    
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: true,
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: Colors.black),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: Text('Aperçu',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
                        textAlign: TextAlign.center),
                  ),
                  SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(widget.imageFile, fit: BoxFit.contain),
                        ),
                      ),
                    ),
                    if (_errorMessage != null)
                      Padding(
                        padding: EdgeInsets.only(top: 16),
                        child: Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(16),

                          child: Row(
                            children: [
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: TextStyle(color: Colors.red, fontSize: 14, fontWeight: FontWeight.w800),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                children: [
                  if (_errorMessage == null) ...[
                    // ✅ Show "Continuer" button when no error
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: ElevatedButton(
                        onPressed: _isVerifying ? null : _handleContinue,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFF1976D2),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                        ),
                        child: _isVerifying
                            ? Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  ),
                                  SizedBox(width: 10),
                                  Text('Vérification en cours...', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                                ],
                              )
                            : Text('Continuer', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      ),
                    ),
                    SizedBox(height: 10),
                    // ✅ Retake button as Outlined when no error
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: OutlinedButton(
                        onPressed: _isVerifying ? null : widget.onRetake,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.grey.shade700,
                          side: BorderSide(color: Colors.grey.shade300),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: Text('Reprendre la photo', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                      ),
                    ),
                  ] else ...[
                    // ✅ Error state → Retake as filled button
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: ElevatedButton(
                        onPressed: widget.onRetake,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFF1976D2),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                        ),
                        child: Text('Reprendre la photo', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      ),
                    ),
                    SizedBox(height: 10),
                    // ✅ Error state → "Ne pas vérifier"
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: TextButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          Navigator.of(context).pop();
                        },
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
                  ],
                  SizedBox(height: 16),
                  PoweredBySotaBoost(),
                ],
              ),
            )

          ],
        ),
      ),
    );
  }
}


