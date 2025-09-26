import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../../sotaid_plugin.dart';
import 'video_preview_page.dart';
import 'powered_by_widget.dart';

class FaceCaptureWidget extends StatefulWidget {
  final VerificationSession session;
  final SotaIdPlugin plugin;
  final Function(File, VerificationResponse) onFaceCaptured;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  const FaceCaptureWidget({
    Key? key,
    required this.session,
    required this.plugin,
    required this.onFaceCaptured,
    required this.onPrevious,
    required this.onNext,
  }) : super(key: key);

  @override
  _FaceCaptureWidgetState createState() => _FaceCaptureWidgetState();
}

class _FaceCaptureWidgetState extends State<FaceCaptureWidget> {
  File? _faceVideo;
  bool _isLoading = false;
  bool _isRequestingPermission = false;
  bool _isProcessing = false;
  int _processingTime = 0;
  Timer? _processingTimer;
  bool _showAdditionalInstructions = false;
  bool _hasCheckedPermission = false;

  @override
  void initState() {
    super.initState();
    // Reset permission check when widget is initialized
    _hasCheckedPermission = false;
  }

  @override
  void dispose() {
    _processingTimer?.cancel();
    super.dispose();
  }

  // Reset permission state to allow asking again
  void resetPermissionState() {
    setState(() {
      _hasCheckedPermission = false;
    });
  }



  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).padding.bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Instructions', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black)),
          SizedBox(height: 20),
          _buildStepTile(
            imageUrl: 'https://www.sotaid.com/img/GIF11.gif',
            title: 'Étape 1',
            description: 'Centrez votre visage. Vous devez être seul dans le cadre.',
          ),
          // Only show head turn instruction for active liveness detection
          if (widget.plugin.livenessDetectionType == 'active')
            _buildStepTile(
              imageUrl: 'https://www.sotaid.com/img/GIF12.gif',
              title: 'Étape 2',
              description: 'Tournez votre visage vers la droite puis vers la gauche.',
            ),
          InkWell(
            onTap: () => setState(() => _showAdditionalInstructions = !_showAdditionalInstructions),
            child: Row(children: [
              Text('Autres instructions', style: TextStyle(color: Colors.blue, fontWeight: FontWeight.w500, fontSize: 16)),
              SizedBox(width: 8),
              Icon(_showAdditionalInstructions ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: Colors.blue),
            ]),
          ),
          if (_showAdditionalInstructions) ...[
            SizedBox(height: 16),
            _buildInstructionItem(Icons.phone_android, "Maintenir l'appareil photo droit devant votre visage."),
            _buildInstructionItem(Icons.accessibility, 'Rester stable, neutre et détendu avec un visage naturel.'),
            _buildInstructionItem(Icons.remove_red_eye_outlined, 'Enlever les objets parasites (lunettes, casquette...).'),
            _buildInstructionItem(Icons.light_mode_outlined, "Éviter d'être à contre lumière (contraste élevé)."),
          ],
          Spacer(),
          if (_faceVideo != null)
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.green.shade200)),
              child: Row(children: [
                Icon(Icons.check_circle, color: Colors.green, size: 24),
                SizedBox(width: 12),
                Expanded(child: Text('Vidéo approuvée et prête pour la vérification', style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.w500))),
              ]),
            ),

          if (_isLoading) ...[
            SizedBox(height: 20),
            Row(children: [
              SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: 12),
              Text('Enregistrement en cours...'),
            ]),
          ],
          if (_isProcessing) ...[
            SizedBox(height: 20),
            Row(children: [
              SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: 12),
              Text('Traitement en cours... ${_processingTime}s'),
            ]),
          ],
          SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _faceVideo != null && !_isLoading && !_isProcessing ? _verifyFace : 
                        (_isLoading || _isProcessing || _isRequestingPermission) ? null : 
                        _recordVideo,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue, 
                foregroundColor: Colors.white, 
                padding: EdgeInsets.symmetric(vertical: 16), 
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
              ),
              child: Text(
                _isProcessing ? 'Vérification en cours...' : 
                (_faceVideo != null ? 'Continuer' : 'Commencer'), 
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)
              ),
            ),
          ),
          SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: _isLoading || _isProcessing ? null : widget.onPrevious,
              child: Text('Non, ne pas vérifier', style: TextStyle(color: Colors.grey.shade600, fontSize: 14, decoration: TextDecoration.underline)),
            ),
          ),
          SizedBox(height: 16),
          Center(child: PoweredBySotaBoost()),
        ],
      ),
    );
  }

  Widget _buildStepTile({required String imageUrl, required String title, required String description}) {
    return Container(
      padding: EdgeInsets.all(16),
      margin: EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), color: Colors.grey.shade300),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(imageUrl, fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => Container(color: Colors.grey.shade300, child: Icon(Icons.face, color: Colors.grey.shade600))),
          ),
        ),
        SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black)),
            SizedBox(height: 4),
            Text(description, style: TextStyle(fontSize: 14, color: Colors.grey.shade700)),
          ]),
        ),
      ]),
    );
  }

  Widget _buildInstructionItem(IconData icon, String text) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Row(children: [
        SizedBox(width: 24, height: 24, child: Icon(icon, size: 20, color: Colors.grey.shade600)),
        SizedBox(width: 12),
        Expanded(child: Text(text, style: TextStyle(fontSize: 14, color: Colors.grey.shade700))),
      ]),
    );
  }

  Future<void> _recordVideo() async {
    try {
      setState(() {
        _isLoading = true;
        _faceVideo = null; // Clear previous video when starting new recording
      });
      
      // Reset permission check when user returns and tries again
      if (!_hasCheckedPermission) {
        _hasCheckedPermission = true;
      }
      
      bool hasCameraPermission = await widget.plugin.checkCameraPermission();
      if (!hasCameraPermission) {
        setState(() {
          _isRequestingPermission = true;
        });
        hasCameraPermission = await widget.plugin.requestCameraPermission();
        setState(() {
          _isRequestingPermission = false;
        });
        if (!hasCameraPermission) {
          setState(() {
            _isLoading = false;
            _hasCheckedPermission = false; // Reset to allow asking again
          });
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Permission caméra refusée. Vous pouvez l'activer dans les paramètres."), duration: Duration(seconds: 3)));
          return;
        }
      }
      final File? video = await widget.plugin.recordFaceVideo(context);
      setState(() {
        _isLoading = false;
      });
      if (video != null) {
        final result = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (context) => VideoPreviewPage(
              videoFile: video,
              onRetake: () => Navigator.of(context).pop(false),
              onContinue: () async {
                setState(() {
                  _faceVideo = video;
                });
                try {
                  await _verifyFace();
                  Navigator.of(context).pop(true);
                } catch (e) {
                  // Let the preview page handle the error display
                  rethrow;
                }
              },
              onError: (String error) {
                print('Video verification error: $error');
              },
            ),
          ),
        );
        if (result == false) {
          _recordVideo();
        }
      }
    } catch (_) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _verifyFace() async {
    if (_faceVideo == null) return;
    try {
      setState(() {
        _isProcessing = true;
        _processingTime = 0;
      });
      _processingTimer = Timer.periodic(Duration(seconds: 1), (timer) {
        setState(() {
          _processingTime++;
        });
        if (_processingTime >= 10) {
          timer.cancel();
          _processingTimer = null;
          // Only call _completeVerification if we're still processing
          if (_isProcessing) {
            _completeVerification();
          }
        }
      });
      final response = await widget.plugin.verifyFace(
        widget.session.id,
        _faceVideo!,
        widget.session.verificationType,
      );
      
      // Cancel timer immediately when we get a response
      _processingTimer?.cancel();
      _processingTimer = null;
      
      setState(() {
        _isProcessing = false;
      });
      
      if (response.status == 'verified' || response.status == 'failed' || response.status == 'requires_manual_verification') {
        widget.onFaceCaptured(_faceVideo!, response);
        return;
      } else if (response.status == 'bad') {
        // Throw error to be handled by preview page
        final errors = response.errors;
        if (errors != null) {
          // Get the first error message from the errors object
          for (final error in errors.values) {
            if (error != null && error.toString().isNotEmpty) {
              throw Exception(error.toString());
            }
          }
        }
        throw Exception(_getVideoErrorType(response));
      } else {
        widget.onFaceCaptured(_faceVideo!, response);
        return;
      }
    } catch (e) {
      _processingTimer?.cancel();
      setState(() {
        _isProcessing = false;
      });
      // Re-throw error to be handled by preview page
      rethrow;
    }
  }

  String _getVideoErrorType(VerificationResponse response) {
    final errors = response.errors;
    if (errors != null) {
      // Simply return 'error' if errors exist - let the error message be displayed directly
      return 'error';
    }
    final message = response.message?.toLowerCase();
    if (response.status == 'failed' && message != null) {
      if (message.contains('face')) return 'face_found';
      if (message.contains('contrast') || message.contains('lighting')) return 'bad_quality_contraste';
      if (message.contains('movement') || message.contains('head')) return 'bad_quality_head_move';
    }
    return 'bad_quality';
  }



  void _completeVerification() {
    setState(() {
      _isProcessing = false;
    });
    // Only call onNext if we don't have a response yet
    // This prevents overriding the response-based navigation
  }

}


