import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import '../../../../core/utils/ui_scale.dart';

import '../controllers/gratitude_controller.dart';

enum CameraCaptureMode { photo, video }

enum _CameraPageState { capturing, recording, paused, preview, composing }

/// Returned when the user captures media and taps Post / Post with Thoughts.
class CameraCaptureResult {
  CameraCaptureResult({required this.media, this.thoughts});
  final SelectedGratitudeMedia media;
  final String? thoughts;
}

class GratitudeCameraPage extends StatefulWidget {
  const GratitudeCameraPage({super.key});

  @override
  State<GratitudeCameraPage> createState() => _GratitudeCameraPageState();
}

class _GratitudeCameraPageState extends State<GratitudeCameraPage>
    with WidgetsBindingObserver {
  CameraController? _cameraController;
  CameraDescription? _currentCamera;
  List<CameraDescription> _availableCameras = [];
  CameraCaptureMode _mode = CameraCaptureMode.photo;
  bool _isLoadingCamera = true;
  final ImagePicker _imagePicker = ImagePicker();

  // State machine
  _CameraPageState _pageState = _CameraPageState.capturing;

  // Captured media
  XFile? _capturedFile;
  Uint8List? _capturedPreviewBytes;
  GratitudeMediaType? _capturedMediaType;

  // Video recording
  Timer? _recordingTimer;
  int _recordingSeconds = 0;
  static const int _maxRecordingSeconds = 5;

  // Video preview playback
  VideoPlayerController? _videoPlayerController;

  // Composing text
  final TextEditingController _thoughtsController = TextEditingController();

  // Loading state for post actions
  bool _isPosting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (!mounted) return;
      if (cameras.isEmpty) {
        Get.snackbar(
          'Camera Error',
          'No camera found on this device.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFFF5722),
          colorText: Colors.white,
        );
        Get.back();
        return;
      }
      _availableCameras = cameras;
      await _setCamera(cameras.first);
    } catch (e) {
      if (!mounted) return;
      Get.snackbar(
        'Camera Error',
        'Unable to access camera. Please check permissions.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
      Get.back();
    }
  }

  Future<void> _setCamera(CameraDescription description) async {
    setState(() {
      _isLoadingCamera = true;
    });

    final previous = _cameraController;
    _cameraController = null;
    CameraController? controller;
    CameraException? lastError;

    final presets = _presetsFor(description, _mode);

    await previous?.dispose();

    for (final preset in presets) {
      final candidate = CameraController(
        description,
        preset,
        enableAudio: true,
      );

      try {
        await candidate.initialize();
        try {
          await candidate.resumePreview();
        } catch (_) {}
        try {
          await candidate.lockCaptureOrientation(DeviceOrientation.portraitUp);
        } catch (_) {}
        try {
          await candidate.setFocusMode(FocusMode.auto);
        } catch (_) {}
        try {
          await candidate.setExposureMode(ExposureMode.auto);
        } catch (_) {}
        try {
          await candidate.setFlashMode(FlashMode.off);
        } catch (_) {}

        controller = candidate;
        break;
      } on CameraException catch (e) {
        lastError = e;
        await candidate.dispose();
      }
    }

    if (!mounted) {
      await controller?.dispose();
      return;
    }

    if (controller == null) {
      setState(() {
        _cameraController = null;
        _isLoadingCamera = false;
      });
      debugPrint(
        '[GratitudeCamera] Failed to initialize camera: '
        '${lastError?.description ?? lastError?.code ?? 'unknown error'}',
      );
      Get.snackbar(
        'Camera Error',
        'Failed to initialize this camera. Please try switching cameras.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
      return;
    }

    setState(() {
      _cameraController = controller;
      _currentCamera = description;
      _isLoadingCamera = false;
    });

    await previous?.dispose();
  }

  List<ResolutionPreset> _presetsFor(
    CameraDescription description,
    CameraCaptureMode mode,
  ) {
    if (mode == CameraCaptureMode.video) {
      return const <ResolutionPreset>[
        ResolutionPreset.high,
        ResolutionPreset.medium,
      ];
    }

    final bool isFront = description.lensDirection == CameraLensDirection.front;
    return isFront
        ? const <ResolutionPreset>[
            ResolutionPreset.max,
            ResolutionPreset.veryHigh,
            ResolutionPreset.high,
            ResolutionPreset.medium,
          ]
        : const <ResolutionPreset>[
            ResolutionPreset.ultraHigh,
            ResolutionPreset.max,
            ResolutionPreset.veryHigh,
            ResolutionPreset.high,
          ];
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      if (_pageState == _CameraPageState.recording ||
          _pageState == _CameraPageState.paused) {
        _recordingTimer?.cancel();
        try {
          _cameraController?.stopVideoRecording();
        } catch (_) {}
        if (mounted) {
          setState(() {
            _recordingSeconds = 0;
            _pageState = _CameraPageState.capturing;
          });
        }
      }
      _cameraController?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      if (_pageState == _CameraPageState.capturing && _currentCamera != null) {
        _setCamera(_currentCamera!);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    _recordingTimer?.cancel();
    _videoPlayerController?.dispose();
    _thoughtsController.dispose();
    super.dispose();
  }

  Future<void> _switchCamera() async {
    if (_availableCameras.length < 2 || _isLoadingCamera) {
      return;
    }
    final currentIndex = _availableCameras.indexOf(_currentCamera!);
    final nextIndex = (currentIndex + 1) % _availableCameras.length;
    await _setCamera(_availableCameras[nextIndex]);
  }

  Future<void> _changeMode(CameraCaptureMode mode) async {
    if (_mode == mode || _isLoadingCamera) return;

    setState(() {
      _mode = mode;
    });

    final camera = _currentCamera;
    if (camera != null && _pageState == _CameraPageState.capturing) {
      await _setCamera(camera);
    }
  }

  Future<void> _pickFromGallery({required bool isVideo}) async {
    try {
      final XFile? file = isVideo
          ? await _imagePicker.pickVideo(
              source: ImageSource.gallery,
              maxDuration: const Duration(minutes: 5),
            )
          : await _imagePicker.pickImage(
              source: ImageSource.gallery,
              imageQuality: 85,
              maxWidth: 2048,
            );
      if (file == null) return;
      if (!mounted) return;

      Uint8List? previewBytes;
      VideoPlayerController? vp;

      if (isVideo) {
        try {
          vp = VideoPlayerController.file(File(file.path));
          await vp.initialize();
          vp.setLooping(true);
          await vp.play();
        } catch (_) {
          vp?.dispose();
          vp = null;
        }
        previewBytes = await generateGratitudeVideoThumbnailBytes(file);
      } else {
        try {
          previewBytes = await file.readAsBytes();
        } catch (_) {
          previewBytes = null;
        }
      }

      if (!mounted) {
        vp?.dispose();
        return;
      }

      // Enter preview (pre-posting) flow instead of returning immediately
      _videoPlayerController?.dispose();
      setState(() {
        _capturedFile = file;
        _capturedMediaType = isVideo
            ? GratitudeMediaType.video
            : GratitudeMediaType.image;
        _capturedPreviewBytes = previewBytes;
        _videoPlayerController = vp;
        _pageState = _CameraPageState.preview;
      });
    } catch (e) {
      if (!mounted) return;
      final label = isVideo ? 'video' : 'photo';
      Get.snackbar(
        'Gallery',
        'Unable to select $label. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    }
  }

  Future<void> _handleCapture() async {
    if (_isLoadingCamera) return;
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;

    if (_mode == CameraCaptureMode.photo) {
      try {
        final file = await controller.takePicture();
        Uint8List? previewBytes;
        try {
          previewBytes = await file.readAsBytes();
        } catch (_) {}
        if (!mounted) return;
        setState(() {
          _capturedFile = file;
          _capturedPreviewBytes = previewBytes;
          _capturedMediaType = GratitudeMediaType.image;
          _pageState = _CameraPageState.preview;
        });
      } catch (e) {
        if (!mounted) return;
        Get.snackbar(
          'Capture Failed',
          'Unable to capture photo. Please try again.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFFF5722),
          colorText: Colors.white,
        );
      }
    } else {
      // Start video recording
      try {
        await controller.startVideoRecording();
        if (!mounted) return;
        setState(() {
          _pageState = _CameraPageState.recording;
          _recordingSeconds = 0;
        });
        _startRecordingTimer();
      } catch (e) {
        if (!mounted) return;
        Get.snackbar(
          'Recording Failed',
          'Unable to start recording. Please try again.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFFFF5722),
          colorText: Colors.white,
        );
      }
    }
  }

  void _startRecordingTimer() {
    _recordingTimer?.cancel();
    _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _recordingSeconds++;
      });
      if (_recordingSeconds >= _maxRecordingSeconds) {
        _finishRecording();
      }
    });
  }

  Future<void> _pauseRecording() async {
    if (_pageState != _CameraPageState.recording) return;
    final controller = _cameraController;
    if (controller == null) return;
    try {
      await controller.pauseVideoRecording();
      _recordingTimer?.cancel();
      if (!mounted) return;
      setState(() {
        _pageState = _CameraPageState.paused;
      });
    } catch (_) {
      await _finishRecording();
    }
  }

  Future<void> _resumeRecording() async {
    if (_pageState != _CameraPageState.paused) return;
    final controller = _cameraController;
    if (controller == null) return;
    try {
      await controller.resumeVideoRecording();
      if (!mounted) return;
      setState(() {
        _pageState = _CameraPageState.recording;
      });
      _startRecordingTimer();
    } catch (_) {
      await _finishRecording();
    }
  }

  Future<void> _finishRecording() async {
    if (_pageState != _CameraPageState.recording &&
        _pageState != _CameraPageState.paused) {
      return;
    }
    _recordingTimer?.cancel();
    final controller = _cameraController;
    if (controller == null) return;
    try {
      if (_pageState == _CameraPageState.paused) {
        try {
          await controller.resumeVideoRecording();
        } catch (_) {}
      }
      final file = await controller.stopVideoRecording();
      if (!mounted) return;

      VideoPlayerController? vp;
      Uint8List? previewBytes;
      try {
        vp = VideoPlayerController.file(File(file.path));
        await vp.initialize();
        vp.setLooping(true);
        await vp.play();
      } catch (_) {
        vp?.dispose();
        vp = null;
      }
      previewBytes = await generateGratitudeVideoThumbnailBytes(file);

      if (!mounted) {
        vp?.dispose();
        return;
      }

      setState(() {
        _capturedFile = file;
        _capturedMediaType = GratitudeMediaType.video;
        _capturedPreviewBytes = previewBytes;
        _videoPlayerController = vp;
        _pageState = _CameraPageState.preview;
        _recordingSeconds = 0;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _pageState = _CameraPageState.capturing;
        _recordingSeconds = 0;
      });
      Get.snackbar(
        'Recording Failed',
        'Unable to finish recording. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFFF5722),
        colorText: Colors.white,
      );
    }
  }

  Future<void> _cancelRecording() async {
    _recordingTimer?.cancel();
    final controller = _cameraController;
    if (controller != null) {
      try {
        if (_pageState == _CameraPageState.paused) {
          try {
            await controller.resumeVideoRecording();
          } catch (_) {}
        }
        await controller.stopVideoRecording();
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _recordingSeconds = 0;
      _pageState = _CameraPageState.capturing;
    });
  }

  // ─── Preview & Post ────────────────────────────────────────────────────

  void _cancelPreview() {
    _videoPlayerController?.dispose();
    _videoPlayerController = null;
    _capturedFile = null;
    _capturedPreviewBytes = null;
    _capturedMediaType = null;
    _thoughtsController.clear();
    setState(() {
      _pageState = _CameraPageState.capturing;
    });
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) {
      if (_currentCamera != null) {
        _setCamera(_currentCamera!);
      } else {
        _initializeCamera();
      }
    }
  }

  void _handlePost() {
    if (_capturedFile == null || _capturedMediaType == null || _isPosting) {
      return;
    }
    setState(() => _isPosting = true);
    Navigator.of(context).pop(
      CameraCaptureResult(
        media: SelectedGratitudeMedia(
          file: _capturedFile!,
          type: _capturedMediaType!,
          previewBytes: _capturedPreviewBytes,
        ),
      ),
    );
  }

  void _enterComposing() {
    setState(() {
      _pageState = _CameraPageState.composing;
    });
  }

  void _exitComposing() {
    setState(() {
      _pageState = _CameraPageState.preview;
    });
  }

  void _handleSubmitThoughts() {
    if (_capturedFile == null || _capturedMediaType == null || _isPosting) {
      return;
    }
    setState(() => _isPosting = true);
    final thoughts = _thoughtsController.text.trim();
    Navigator.of(context).pop(
      CameraCaptureResult(
        media: SelectedGratitudeMedia(
          file: _capturedFile!,
          type: _capturedMediaType!,
          previewBytes: _capturedPreviewBytes,
        ),
        thoughts: thoughts.isEmpty ? null : thoughts,
      ),
    );
  }

  // ─── Build helpers ─────────────────────────────────────────────────────

  Widget _buildCameraLivePreview() {
    final controller = _cameraController;
    if (_isLoadingCamera ||
        controller == null ||
        !controller.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth == 0 || constraints.maxHeight == 0) {
          return const SizedBox.shrink();
        }
        final previewSize = controller.value.previewSize;
        if (previewSize == null) return CameraPreview(controller);
        final bool isPortrait = constraints.maxHeight >= constraints.maxWidth;
        final double pw = isPortrait ? previewSize.height : previewSize.width;
        final double ph = isPortrait ? previewSize.width : previewSize.height;
        return ClipRect(
          child: FittedBox(
            fit: BoxFit.cover,
            alignment: Alignment.center,
            child: SizedBox(
              width: pw,
              height: ph,
              child: CameraPreview(controller),
            ),
          ),
        );
      },
    );
  }

  Widget _buildModeSelector() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _ModeChip(
          label: 'Photo',
          isActive: _mode == CameraCaptureMode.photo,
          onTap: () => _changeMode(CameraCaptureMode.photo),
        ),
        const SizedBox(width: 12),
        _ModeChip(
          label: 'Video',
          isActive: _mode == CameraCaptureMode.video,
          onTap: () => _changeMode(CameraCaptureMode.video),
        ),
      ],
    );
  }

  Widget _buildGalleryOptions() {
    return Row(
      children: [
        Expanded(
          child: _GalleryOptionButton(
            icon: Icons.photo_library_outlined,
            label: 'Gallery Photo',
            onTap: () => _pickFromGallery(isVideo: false),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _GalleryOptionButton(
            icon: Icons.video_library_outlined,
            label: 'Gallery Video',
            onTap: () => _pickFromGallery(isVideo: true),
          ),
        ),
      ],
    );
  }

  Widget _buildMediaDisplay() {
    if (_capturedMediaType == GratitudeMediaType.video) {
      final vp = _videoPlayerController;
      if (vp != null && vp.value.isInitialized) {
        return FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: vp.value.size.width,
            height: vp.value.size.height,
            child: VideoPlayer(vp),
          ),
        );
      }
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.videocam, color: Colors.white54, size: 48),
            SizedBox(height: 8),
            Text(
              'Video preview unavailable',
              style: TextStyle(color: Colors.white54),
            ),
          ],
        ),
      );
    }
    if (_capturedPreviewBytes != null) {
      return Image.memory(
        _capturedPreviewBytes!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }
    if (_capturedFile != null) {
      return Image.file(
        File(_capturedFile!.path),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }
    return const SizedBox.shrink();
  }

  // ─── Main build ────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_pageState == _CameraPageState.preview ||
        _pageState == _CameraPageState.composing) {
      return _buildMediaScreen();
    }
    return _buildCameraScreen();
  }

  // ── Camera screen (capturing / recording / paused) ─────────────────────

  Widget _buildCameraScreen() {
    final isCapturing = _pageState == _CameraPageState.capturing;
    final isRecording = _pageState == _CameraPageState.recording;
    final isPaused = _pageState == _CameraPageState.paused;
    final canSwitchCamera =
        !_isLoadingCamera && _availableCameras.length >= 2 && isCapturing;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(
              color: Colors.black,
              child: _buildCameraLivePreview(),
            ),
          ),

          // Recording / paused indicator + timer
          if (isRecording || isPaused)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: UiScale.s(16),
                    vertical: UiScale.s(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isRecording ? Icons.circle : Icons.pause,
                        color: isRecording ? Colors.red : Colors.white,
                        size: UiScale.s(14),
                      ),
                      SizedBox(width: UiScale.s(8)),
                      Text(
                        '${_recordingSeconds}s / ${_maxRecordingSeconds}s'
                        '${isPaused ? '  (Paused)' : ''}',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: UiScale.s(14),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Camera-switch (top-right)
          if (isCapturing && !_isLoadingCamera && canSwitchCamera)
            Positioned(
              top: MediaQuery.of(context).padding.top + UiScale.s(8),
              right: UiScale.s(12),
              child: _TopActionButton(
                icon: Icons.cameraswitch,
                onPressed: _switchCamera,
              ),
            ),

          // Bottom controls
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  UiScale.s(24),
                  UiScale.s(16),
                  UiScale.s(24),
                  UiScale.s(32),
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black87],
                  ),
                ),
                child: _buildCameraBottomControls(
                  isCapturing,
                  isRecording,
                  isPaused,
                ),
              ),
            ),
          ),

          // Loading overlay
          if (_isLoadingCamera)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.45),
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),
            ),

          // Close button – LAST in Stack so it's always tappable
          if (isCapturing || _isLoadingCamera)
            Positioned(
              top: MediaQuery.of(context).padding.top + UiScale.s(8),
              left: UiScale.s(12),
              child: _TopActionButton(
                icon: Icons.close,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCameraBottomControls(
    bool isCapturing,
    bool isRecording,
    bool isPaused,
  ) {
    if (isPaused) {
      return Row(
        children: [
          Expanded(
            child: _PreviewActionButton(
              label: 'Cancel',
              icon: Icons.close,
              backgroundColor: Colors.white.withValues(alpha: 0.15),
              onTap: _cancelRecording,
            ),
          ),
          SizedBox(width: UiScale.s(12)),
          Expanded(
            child: _PreviewActionButton(
              label: 'Resume',
              icon: Icons.play_arrow,
              backgroundColor: Colors.redAccent,
              onTap: _resumeRecording,
            ),
          ),
        ],
      );
    }

    if (isRecording) {
      return Center(
        child: GestureDetector(
          onTap: _pauseRecording,
          child: Container(
            width: UiScale.s(80),
            height: UiScale.s(80),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.red, width: UiScale.s(4)),
              color: Colors.redAccent,
            ),
            child: Center(
              child: Icon(
                Icons.pause,
                color: Colors.white,
                size: UiScale.s(30),
              ),
            ),
          ),
        ),
      );
    }

    final isVideoMode = _mode == CameraCaptureMode.video;
    final captureColor = isVideoMode ? Colors.red : const Color(0xFF1F88F3);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildModeSelector(),
        SizedBox(height: UiScale.s(16)),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GestureDetector(
              onTap: _isLoadingCamera ? null : _handleCapture,
              child: Container(
                width: UiScale.s(80),
                height: UiScale.s(80),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: captureColor, width: UiScale.s(4)),
                ),
                child: Center(
                  child: Container(
                    width: UiScale.s(60),
                    height: UiScale.s(60),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: captureColor,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildGalleryOptions(),
      ],
    );
  }

  // ── Media screen (preview / composing) ─────────────────────────────────

  Widget _buildMediaScreen() {
    final isComposing = _pageState == _CameraPageState.composing;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      backgroundColor: Colors.black,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Positioned.fill(child: _buildMediaDisplay()),

          // Semi-transparent overlay on both preview and composing
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: isComposing ? 0.65 : 0.35),
            ),
          ),

          Positioned(
            top: MediaQuery.of(context).padding.top + UiScale.s(8),
            left: UiScale.s(12),
            child: _TopActionButton(
              icon: isComposing ? Icons.arrow_back : Icons.close,
              onPressed: isComposing ? _exitComposing : _cancelPreview,
            ),
          ),

          if (isComposing)
            Positioned(
              left: 0,
              right: 0,
              bottom: bottomInset,
              child: SafeArea(
                top: false,
                bottom: bottomInset == 0,
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                    UiScale.s(24),
                    UiScale.s(16),
                    UiScale.s(24),
                    UiScale.s(24),
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Share your thoughts',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: UiScale.s(18),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: UiScale.s(12)),
                      TextField(
                        controller: _thoughtsController,
                        maxLines: 4,
                        minLines: 2,
                        maxLength: 1000,
                        autofocus: true,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                        decoration: InputDecoration(
                          hintText: 'What are you grateful for?',
                          hintStyle: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: 16,
                          ),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.1),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color: Colors.white.withValues(alpha: 0.3),
                              width: 1,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                              color: Colors.white,
                              width: 1.2,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          counterStyle: TextStyle(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 11,
                          ),
                        ),
                      ),
                      SizedBox(height: UiScale.s(12)),
                      SizedBox(
                        width: double.infinity,
                        child: _PreviewActionButton(
                          label: 'Submit',
                          icon: Icons.send,
                          backgroundColor: const Color(0xFF1F88F3),
                          onTap: _handleSubmitThoughts,
                          isLoading: _isPosting,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                    UiScale.s(24),
                    UiScale.s(20),
                    UiScale.s(24),
                    UiScale.s(32),
                  ),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black87],
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _PreviewActionButton(
                              label: 'Cancel',
                              icon: Icons.close,
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.15,
                              ),
                              onTap: _cancelPreview,
                            ),
                          ),
                          SizedBox(width: UiScale.s(12)),
                          Expanded(
                            child: _PreviewActionButton(
                              label: 'Post',
                              icon: Icons.send,
                              backgroundColor: const Color(0xFF1F88F3),
                              onTap: _handlePost,
                              isLoading: _isPosting,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: UiScale.s(12)),
                      SizedBox(
                        width: double.infinity,
                        child: _PreviewActionButton(
                          label: 'Post with your Thoughts',
                          icon: Icons.edit_note,
                          backgroundColor: const Color(0xFF7C3AED),
                          onTap: _enterComposing,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? Colors.white : Colors.white24,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.black : Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _GalleryOptionButton extends StatelessWidget {
  const _GalleryOptionButton({
    required this.icon,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: enabled ? 1 : 0.4,
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
              width: 1,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopActionButton extends StatelessWidget {
  const _TopActionButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Material(
      color: Colors.black.withValues(alpha: 0.35),
      shape: const CircleBorder(),
      child: IconButton(
        icon: Icon(
          icon,
          color: enabled ? Colors.white : Colors.white.withValues(alpha: 0.4),
        ),
        onPressed: onPressed,
      ),
    );
  }
}

class _PreviewActionButton extends StatelessWidget {
  const _PreviewActionButton({
    required this.label,
    required this.icon,
    required this.backgroundColor,
    required this.onTap,
    this.isLoading = false,
  });

  final String label;
  final IconData icon;
  final Color backgroundColor;
  final VoidCallback onTap;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: isLoading ? 0.7 : 1.0,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isLoading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              else
                Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text(
                isLoading ? 'Posting...' : label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
