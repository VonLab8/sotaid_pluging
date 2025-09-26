import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'face_outline_painter.dart';

class CustomFaceRecordingWidget extends StatefulWidget {
  final Function(File) onVideoRecorded;
  final VoidCallback onCancel;
  final String livenessDetectionType;

  const CustomFaceRecordingWidget({
    Key? key,
    required this.onVideoRecorded,
    required this.onCancel,
    this.livenessDetectionType = 'active',
  }) : super(key: key);

  @override
  _CustomFaceRecordingWidgetState createState() => _CustomFaceRecordingWidgetState();
}

class _CustomFaceRecordingWidgetState extends State<CustomFaceRecordingWidget> with TickerProviderStateMixin {
  CameraController? _cameraController;
  bool _isRecording = false;
  bool _isInitialized = false;
  String _currentInstruction = '';
  Timer? _instructionTimer;
  int _instructionStep = 0;
  late AnimationController _frameAnimationController;
  late AnimationController _pulseAnimationController;

  List<Map<String, dynamic>> get _instructions {
    if (widget.livenessDetectionType == 'passive') {
      return [
        {'text': 'Regardez directement la caméra', 'duration': 4},
      ];
    } else {
      return [
        {'text': 'Regardez directement la caméra', 'duration': 2},
        {'text': 'Tournez légèrement la tête vers la gauche', 'duration': 4},
        {'text': 'Tournez légèrement la tête vers la droite', 'duration': 4},
      ];
    }
  }

  @override
  void initState() {
    super.initState();
    _frameAnimationController = AnimationController(duration: Duration(milliseconds: 800), vsync: this);
    _pulseAnimationController = AnimationController(duration: Duration(milliseconds: 1500), vsync: this)..repeat(reverse: true);
    _initializeCamera();
  }

  @override
  void dispose() {
    _instructionTimer?.cancel();
    _frameAnimationController.dispose();
    _pulseAnimationController.dispose();
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      CameraDescription? frontCamera;
      for (final camera in cameras) {
        if (camera.lensDirection == CameraLensDirection.front) {
          frontCamera = camera;
          break;
        }
      }
      if (frontCamera == null) {
        throw Exception('Front camera not found');
      }
      _cameraController = CameraController(frontCamera, ResolutionPreset.high, enableAudio: false);
      await _cameraController!.initialize();
      try {
        await _cameraController!.setFlashMode(FlashMode.off);
      } catch (_) {}
      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erreur lors de l'initialisation de la caméra: $e")));
      }
    }
  }

  Future<void> _startRecording() async {
    if (!_isInitialized || _cameraController == null) return;
    try {
      await _cameraController!.startVideoRecording();
      setState(() {
        _isRecording = true;
        _instructionStep = 0;
        _currentInstruction = _instructions[0]['text'];
      });
      _frameAnimationController.forward();
      _startInstructionSequence();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erreur lors du démarrage de l'enregistrement: $e")));
    }
  }

  void _startInstructionSequence() {
    _instructionTimer?.cancel();
    void _nextInstruction() {
      if (_instructionStep < _instructions.length) {
        final instruction = _instructions[_instructionStep];
        setState(() {
          _currentInstruction = instruction['text'];
        });
        _instructionTimer = Timer(Duration(seconds: instruction['duration']), () {
          _instructionStep++;
          if (_instructionStep < _instructions.length) {
            _nextInstruction();
          } else {
            _stopRecording();
          }
        });
      }
    }
    _nextInstruction();
  }

  Future<void> _stopRecording() async {
    if (!_isRecording || _cameraController == null) return;
    try {
      final XFile videoFile = await _cameraController!.stopVideoRecording();
      setState(() {
        _isRecording = false;
        _currentInstruction = '';
      });
      _instructionTimer?.cancel();
      _frameAnimationController.reset();
      final File video = File(videoFile.path);
      widget.onVideoRecorded(video);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erreur lors de l'arrêt de l'enregistrement: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized || _cameraController == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text('Enregistrement vidéo'),
          leading: IconButton(
            icon: Icon(Icons.close),
            onPressed: widget.onCancel,
          ),
        ),
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close, color: Colors.white),
          onPressed: widget.onCancel,
        ),
      ),
      body: SafeArea(
        top: false, // Allow camera to use full screen
        bottom: true, // Protect bottom UI elements
        child: Stack(
          children: [
          // Camera preview
          Positioned.fill(
            child: CameraPreview(_cameraController!),
          ),
          
          // Face outline overlay
          Positioned.fill(
            child: CustomPaint(
              painter: FaceOutlinePainter(
                isRecording: _isRecording,
                animationValue: _frameAnimationController.value,
                pulseValue: _pulseAnimationController.value,
              ),
            ),
          ),
          
          // Instructions overlay
          if (_currentInstruction.isNotEmpty)
            Positioned(
              bottom: 60,
              left: 20,
              right: 20,
              child: AnimatedBuilder(
                animation: _pulseAnimationController,
                builder: (context, child) {
                  return Container(
                    padding: EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue.shade200),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Row(
                        //   children: [
                        //     SizedBox(width: 8),
                        //     Text(
                        //       'Instructions',
                        //       style: TextStyle(
                        //         fontSize: 16,
                        //         fontWeight: FontWeight.w600,
                        //       ),
                        //     ),
                        //   ],
                        // ),
                        SizedBox(height: 12),
                        Row(
                          children: [
                            // GIF Container
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.blue.shade200),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  _instructionStep == 0 
                                    ? 'https://www.sotaid.com/img/GIF1.gif'
                                    : _instructionStep == 1 
                                      ? 'https://www.sotaid.com/img/GIF3.gif'
                                      : 'https://www.sotaid.com/img/GIF2.gif',
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Container(
                                    
                                    child: Icon(
                                      _instructionStep == 0 
                                        ? Icons.center_focus_strong
                                        : _instructionStep == 1 
                                          ? Icons.arrow_back
                                          : Icons.arrow_forward,
                                      color: Colors.white,
                                      size: 70,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 12),
                            // Instruction Text
                            Expanded(
                              child: Text(
                                _currentInstruction,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  height: 1.4,
                                ),
                              ),
                            ),
                            // Expanded(child: Text('')),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          
          // Left arrow for "turn left" instruction
          if (_isRecording && _instructionStep == 1)
            Positioned(
              left: 30,
              top: 0,
              bottom: 0,
              child: AnimatedBuilder(
                animation: _pulseAnimationController,
                builder: (context, child) {
                  return Center(
                    child: Transform.scale(
                      scale: 1.0 + (_pulseAnimationController.value * 0.2),
                      child: Container(
                        width: 60,
                        height: 60,
                        // decoration: BoxDecoration(
                        //   color: Colors.white.withOpacity(0.9),
                        //   shape: BoxShape.circle,
                        //   boxShadow: [
                        //     BoxShadow(
                        //       color: Colors.black.withOpacity(0.3),
                        //       blurRadius: 8,
                        //       offset: Offset(2, 2),
                        //     ),
                        //   ],
                        // ),
                        child: Icon(
                          Icons.arrow_back,
                          color: Colors.white,
                          size: 90,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          
          // Right arrow for "turn right" instruction  
          if (_isRecording && _instructionStep == 2)
            Positioned(
              right: 30,
              top: 0,
              bottom: 0,
              child: AnimatedBuilder(
                animation: _pulseAnimationController,
                builder: (context, child) {
                  return Center(
                    child: Transform.scale(
                      scale: 1.0 + (_pulseAnimationController.value * 0.2),
                      child: Container(
                        width: 60,
                        height: 60,
                        // decoration: BoxDecoration(
                        //   color: Colors.white.withOpacity(0.9),
                        //   shape: BoxShape.circle,
                        //   boxShadow: [
                        //     BoxShadow(
                        //       color: Colors.black.withOpacity(0.3),
                        //       blurRadius: 8,
                        //       offset: Offset(2, 2),
                        //     ),
                        //   ],
                        // ),
                        child: Icon(
                          Icons.arrow_forward,
                          color: Colors.white,
                          size: 90,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
                   
          // Record button
          if (!_isRecording)
            Positioned(
              bottom: 40,
              left: 0,
              right: 0,
              child: Center(
                child: GestureDetector(
                  onTap: _startRecording,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.red,
                      border: Border.all(
                        color: Colors.white,
                        width: 4,
                      ),
                    ),
                    child: Icon(
                      Icons.videocam,
                      color: Colors.white,
                      size: 40,
                    ),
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


