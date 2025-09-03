import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import '../../sotaid_plugin.dart';
import 'corner_brackets_painter.dart';
import 'image_preview_screen.dart';

class CustomCameraWidget extends StatefulWidget {
  final String documentSide; // 'front' or 'back'
  final SotaIdPlugin? plugin;
  final VerificationSession? session;
  final String? documentType;
  final String? countryCode;
  final Function(VerificationResponse)? onVerificationComplete;
  final Function(String)? onError;

  const CustomCameraWidget({
    Key? key,
    required this.documentSide,
    this.plugin,
    this.session,
    this.documentType,
    this.countryCode,
    this.onVerificationComplete,
    this.onError,
  }) : super(key: key);

  @override
  _CustomCameraWidgetState createState() => _CustomCameraWidgetState();
}

class _CustomCameraWidgetState extends State<CustomCameraWidget> with WidgetsBindingObserver {
  CameraController? _controller;
  bool _isInitialized = false;
  bool _isCapturing = false;
  bool _hasCheckedPermission = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Reset permission check when widget is initialized
    _hasCheckedPermission = false;
    _initializeCamera();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused) {
      _disposeCamera();
    } else if (state == AppLifecycleState.resumed) {
      if (_controller == null) {
        _initializeCamera();
      }
    }
  }

  Future<void> _initializeCamera() async {
    try {
      await Future.delayed(Duration(milliseconds: 300));
      
      // Check camera permission first
      if (widget.plugin != null) {
        bool hasCameraPermission = await widget.plugin!.checkCameraPermission();
        if (!hasCameraPermission) {
          // Reset permission check when user returns and tries again
          if (!_hasCheckedPermission) {
            _hasCheckedPermission = true;
          }
          
          hasCameraPermission = await widget.plugin!.requestCameraPermission();
          if (!hasCameraPermission) {
            _hasCheckedPermission = false; // Reset to allow asking again
            _showError("Permission caméra refusée. Vous pouvez l'activer dans les paramètres.");
            return;
          }
        }
      }
      
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _showError('Aucune caméra disponible');
        return;
      }
      final backCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      _controller = CameraController(backCamera, ResolutionPreset.high, enableAudio: false);
      await _controller!.initialize();
      try {
        await _controller!.setFlashMode(FlashMode.off);
      } catch (_) {}
      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    } catch (e) {
      _showError("Erreur d'initialisation de la caméra: $e");
      await _disposeCamera();
      if (mounted) {
        setState(() {
          _isInitialized = false;
        });
      }
    }
  }

  void _showError(String message) {
    print('Error in CustomCameraWidget: $message');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.red));
    }
  }

  // Reset permission state to allow asking again
  void resetPermissionState() {
    setState(() {
      _hasCheckedPermission = false;
    });
  }

  Future<void> _captureImage() async {
    if (_controller == null || !_isInitialized || _isCapturing) return;
    if (!_controller!.value.isInitialized) {
      await _reinitializeCameraIfNeeded();
      if (!_isCameraReady()) {
        _showError('Caméra non initialisée. Veuillez réessayer.');
        return;
      }
    }
    setState(() {
      _isCapturing = true;
    });
    try {
      final XFile image = await _controller!.takePicture();
      final File croppedFile = await _cropImageToSafeArea(File(image.path));
      if (!mounted) return;
      final dynamic confirmedFile = await Navigator.of(context).push<dynamic>(
        MaterialPageRoute<dynamic>(
          builder: (context) => ImagePreviewScreen(
            imageFile: croppedFile,
            onRetake: () => Navigator.of(context).pop(null),
            onConfirm: () => Navigator.of(context).pop(croppedFile),
            documentSide: widget.documentSide,
            plugin: widget.plugin,
            session: widget.session,
            documentType: widget.documentType,
            countryCode: widget.countryCode,
            onVerificationComplete: widget.onVerificationComplete,
            onError: widget.onError,
          ),
        ),
      );
      if (confirmedFile != null) {
        await _disposeCamera();
        Navigator.of(context).pop(confirmedFile);
      } else {
        setState(() {
          _isCapturing = false;
        });
      }
    } catch (e) {
      if (e.toString().contains('channel-error') || e.toString().contains('Unable to establish connection')) {
        await _disposeCamera();
        await Future.delayed(Duration(milliseconds: 1000));
        await _initializeCamera();
        if (_controller != null && _isInitialized) {
          try {
            final XFile image = await _controller!.takePicture();
            final File croppedFile = await _cropImageToSafeArea(File(image.path));
            if (!mounted) return;
            final dynamic confirmedFile = await Navigator.of(context).push<dynamic>(
              MaterialPageRoute<dynamic>(
                builder: (context) => ImagePreviewScreen(
                  imageFile: croppedFile,
                  onRetake: () => Navigator.of(context).pop(null),
                  onConfirm: () => Navigator.of(context).pop(croppedFile),
                  documentSide: widget.documentSide,
                  plugin: widget.plugin,
                  session: widget.session,
                  documentType: widget.documentType,
                  countryCode: widget.countryCode,
                  onVerificationComplete: widget.onVerificationComplete,
                  onError: widget.onError,
                ),
              ),
            );
            if (confirmedFile != null) {
              await _disposeCamera();
              Navigator.of(context).pop(confirmedFile);
            } else {
              setState(() {
                _isCapturing = false;
              });
            }
          } catch (retryError) {
            _showError('Erreur lors de la nouvelle tentative de capture: $retryError');
          }
        }
      }
      _showError('Erreur lors de la capture: $e');
      setState(() {
        _isCapturing = false;
      });
    }
  }

  Future<File> _cropImageToSafeArea(File imageFile) async {
    try {
      final Uint8List imageBytes = await imageFile.readAsBytes();
      final img.Image? originalImage = img.decodeImage(imageBytes);
      if (originalImage == null) {
        throw Exception('Failed to decode image');
      }
      final Size previewSize = Size(MediaQuery.of(context).size.width, MediaQuery.of(context).size.height);
      final Rect safeAreaRect = CornerBracketsPainter.getSafeAreaRect(previewSize);
      final double scaleX = originalImage.width / previewSize.width;
      final double scaleY = originalImage.height / previewSize.height;
      final int cropLeft = (safeAreaRect.left * scaleX).round();
      final int cropTop = (safeAreaRect.top * scaleY).round();
      final int cropWidth = (safeAreaRect.width * scaleX).round();
      final int cropHeight = (safeAreaRect.height * scaleY).round();
      final int actualLeft = cropLeft.clamp(0, originalImage.width - 1);
      final int actualTop = cropTop.clamp(0, originalImage.height - 1);
      final int actualWidth = cropWidth.clamp(1, originalImage.width - actualLeft);
      final int actualHeight = cropHeight.clamp(1, originalImage.height - actualTop);
      final img.Image croppedImage = img.copyCrop(originalImage, x: actualLeft, y: actualTop, width: actualWidth, height: actualHeight);
      final String croppedPath = imageFile.path.replaceAll('.jpg', '_cropped.jpg');
      final File croppedFile = File(croppedPath);
      await croppedFile.writeAsBytes(img.encodeJpg(croppedImage));
      return croppedFile;
    } catch (_) {
      return imageFile;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _disposeCamera() async {
    if (_controller != null) {
      await _controller!.dispose();
      _controller = null;
    }
  }

  bool _isCameraReady() {
    return _controller != null && _isInitialized && _controller!.value.isInitialized && !_isCapturing;
  }

  Future<void> _reinitializeCameraIfNeeded() async {
    if (!_isCameraReady()) {
      await _disposeCamera();
      await _initializeCamera();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Colors.white),
              SizedBox(height: 20),
              Text('Initialisation de la caméra...', style: TextStyle(color: Colors.white)),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        top: false,
        bottom: true,
        child: Stack(
          children: [
            Positioned.fill(child: CameraPreview(_controller!)),
            Positioned.fill(child: CustomPaint(painter: CornerBracketsPainter())),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 16,
                  left: 16,
                  right: 16,
                  bottom: 16,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(color: Colors.black.withOpacity(0.5), shape: BoxShape.circle),
                        child: Icon(Icons.close, color: Colors.white, size: 24),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: MediaQuery.of(context).padding.top + 80,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 32),
                child: RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w500, shadows: [
                      Shadow(offset: Offset(0, 1), blurRadius: 3, color: Colors.black.withOpacity(0.5)),
                    ]),
                    children: [
                      TextSpan(text: 'Prenez en photo le '),
                      TextSpan(text: widget.documentSide == 'front' ? 'recto' : 'verso', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                      TextSpan(text: " de votre pièce d'identité"),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 40,
              left: 0,
              right: 0,
              child: Center(
                child: GestureDetector(
                  onTap: _isCameraReady() ? _captureImage : null,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: _isCameraReady() ? Colors.white : Colors.grey,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 4),
                    ),
                    child: _isCapturing
                        ? Center(
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(Colors.grey)),
                            ),
                          )
                        : Icon(Icons.camera, color: _isCameraReady() ? Colors.black : Colors.white, size: 32),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


