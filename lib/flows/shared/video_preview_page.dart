import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'powered_by_widget.dart';

class VideoPreviewPage extends StatefulWidget {
  final File videoFile;
  final VoidCallback onRetake;
  final Future<void> Function() onContinue;
  final Function(String)? onError;

  const VideoPreviewPage({
    Key? key,
    required this.videoFile,
    required this.onRetake,
    required this.onContinue,
    this.onError,
  }) : super(key: key);

  @override
  _VideoPreviewPageState createState() => _VideoPreviewPageState();
}

class _VideoPreviewPageState extends State<VideoPreviewPage> {
  VideoPlayerController? _videoController;
  bool _isVideoInitialized = false;
  bool _isVideoPlaying = false;
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initializeVideoPlayer();
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> _initializeVideoPlayer() async {
    try {
      _videoController = VideoPlayerController.file(widget.videoFile);
      await _videoController!.initialize();
      
      if (mounted) {
        setState(() {
          _isVideoInitialized = true;
          _isLoading = false;
        });
        
        _videoController!.addListener(() {
          if (mounted) {
            setState(() {
              _isVideoPlaying = _videoController!.value.isPlaying;
            });
          }
        });
      }

    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      print('Error initializing video player: $e');
    }
  }

  void _toggleVideoPlayback() {
    if (_videoController != null && _isVideoInitialized) {
      if (_videoController!.value.isPlaying) {
        _videoController!.pause();
      } else {
        _videoController!.play();
      }
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return '$twoDigitMinutes:$twoDigitSeconds';
  }

  Future<void> _handleVerificationSubmission() async {
    if (_isSubmitting) return;
    
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    
    try {
      await widget.onContinue();
    } catch (e) {
      setState(() {
        _isSubmitting = false;
      });
      
      // Extract the actual error message without parsing/translating
      String errorMessage = e.toString();
      if (errorMessage.startsWith('Exception: ')) {
        errorMessage = errorMessage.substring('Exception: '.length);
      }
      
      setState(() {
        _errorMessage = errorMessage;
      });
      widget.onError?.call(errorMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text('Aperçu vidéo', style: TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.w600)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(height: 5),
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Column(
                        children: [
                          Container(
                            height: 250,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.black,
                              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                            ),
                            child: _isLoading
                                ? Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        CircularProgressIndicator(color: Colors.white),
                                        SizedBox(height: 10),
                                        Text('Chargement de la vidéo...', style: TextStyle(color: Colors.white)),
                                      ],
                                    ),
                                  )
                                : _isVideoInitialized && _videoController != null
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                                        child: SizedBox(
                                          height: 250,
                                          child: Center(
                                            child: AspectRatio(
                                              aspectRatio: _videoController!.value.aspectRatio,
                                              child: VideoPlayer(_videoController!),
                                            ),
                                          ),
                                        ),
                                      )
                                    : Center(
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.error_outline, color: Colors.white, size: 48),
                                            SizedBox(height: 16),
                                            Text('Erreur de chargement vidéo', style: TextStyle(color: Colors.white)),
                                          ],
                                        ),
                                      ),
                          ),
                          Container(
                            padding: EdgeInsets.all(16),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(bottom: Radius.circular(16))),
                            child: Column(
                              children: [
                                if (_isVideoInitialized && _videoController != null)
                                  ValueListenableBuilder(
                                    valueListenable: _videoController!,
                                    builder: (context, VideoPlayerValue value, child) {
                                      final position = value.position;
                                      final duration = value.duration;
                                      final progress = duration.inMilliseconds > 0
                                          ? position.inMilliseconds / duration.inMilliseconds
                                          : 0.0;
                                      return Row(
                                        children: [
                                          Container(
                                            width: 26,
                                            height: 26,
                                            decoration: BoxDecoration(color: Colors.blue, borderRadius: BorderRadius.circular(6)),
                                            child: IconButton(
                                              padding: EdgeInsets.zero,
                                              onPressed: _isVideoInitialized ? _toggleVideoPlayback : null,
                                              icon: Icon(_isVideoPlaying ? Icons.pause : Icons.play_arrow, color: Colors.white, size: 18),
                                              tooltip: _isVideoPlaying ? 'Pause' : 'Play',
                                            ),
                                          ),
                                          SizedBox(width: 12),
                                          Expanded(
                                            child: SizedBox(
                                              height: 6,
                                              child: LinearProgressIndicator(
                                                value: progress,
                                                backgroundColor: Colors.grey.shade300,
                                                valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                                              ),
                                            ),
                                          ),
                                          SizedBox(width: 12),
                                          Text('${_formatDuration(position)} / ${_formatDuration(duration)}',
                                              style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
                                        ],
                                      );
                                    },
                                  ),
                                SizedBox(height: 12),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_errorMessage != null)
                      Padding(
                        padding: EdgeInsets.only(top: 16),
                        child: Container(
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
                    // Show "Valider la vérification" button only when there's no error
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _handleVerificationSubmission,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                        ),
                        child: _isSubmitting
                            ? Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(Colors.white)),
                                  ),
                                  SizedBox(width: 10),
                                  Text('Vérification en cours...', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                                ],
                              )
                            : Text('Valider la vérification', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      ),
                    ),
                    SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: OutlinedButton(
                        onPressed: _isSubmitting
                            ? null
                            : () {
                                setState(() {
                                  _errorMessage = null;
                                  _isSubmitting = false;
                                });
                                widget.onRetake();
                              },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.grey.shade700,
                          side: BorderSide(color: Colors.grey.shade300),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: Text('Reprendre la vidéo', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                      ),
                    ),
                  ] else ...[
                    // When there's an error, show filled "Reprendre la vidéo" button and "Ne pas vérifier" button
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _errorMessage = null;
                            _isSubmitting = false;
                          });
                          widget.onRetake();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                        ),
                        child: Text('Reprendre la vidéo', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      ),
                    ),
                    SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: TextButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          Navigator.of(context).pop();
                        },
                        child: Text('Non, ne pas vérifier', style: TextStyle(color: Colors.grey.shade600, fontSize: 14, decoration: TextDecoration.underline)),
                      ),
                    ),
                  ],
                  SizedBox(height: 16),
                  PoweredBySotaBoost(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}


