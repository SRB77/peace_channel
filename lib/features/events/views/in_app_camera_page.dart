import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:peace_channel/core/theme/app_theme.dart';

/// Image bytes and extension captured by [InAppCameraPage].
class InAppCameraResult {
  const InAppCameraResult({
    required this.bytes,
    required this.extension,
  });

  final Uint8List bytes;
  final String extension;
}

/// Full-screen in-app camera capture and review flow that keeps photo capture
/// inside our own Flutter route without launching an external camera Activity.
class InAppCameraPage extends StatefulWidget {
  const InAppCameraPage({
    super.key,
    this.camerasProvider,
  });

  /// Optional override for tests to supply camera descriptions.
  final Future<List<CameraDescription>> Function()? camerasProvider;

  @override
  State<InAppCameraPage> createState() => _InAppCameraPageState();
}

class _InAppCameraPageState extends State<InAppCameraPage>
    with WidgetsBindingObserver {
  List<CameraDescription> _cameras = const <CameraDescription>[];
  CameraController? _controller;
  int _cameraIndex = 0;
  FlashMode _flashMode = FlashMode.auto;

  bool _isInitializing = true;
  bool _isCapturing = false;
  bool _isDisposed = false;
  int _initGeneration = 0;

  String? _errorMessage;
  Uint8List? _capturedBytes;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_loadCamerasAndInitialize());
  }

  @override
  void dispose() {
    _isDisposed = true;
    WidgetsBinding.instance.removeObserver(this);
    final controller = _controller;
    _controller = null;
    if (controller != null) {
      unawaited(controller.dispose());
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isDisposed) return;

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      final controller = _controller;
      if (controller != null) {
        _controller = null;
        unawaited(controller.dispose());
        if (mounted) {
          setState(() {});
        }
      }
      return;
    }

    if (state == AppLifecycleState.resumed) {
      if (_capturedBytes == null && _controller == null) {
        if (_cameras.isNotEmpty) {
          unawaited(_initializeController(_cameras[_cameraIndex]));
        } else {
          unawaited(_loadCamerasAndInitialize());
        }
      }
    }
  }

  Future<void> _loadCamerasAndInitialize() async {
    if (_isDisposed) return;
    setState(() {
      _isInitializing = true;
      _errorMessage = null;
    });

    try {
      final provider = widget.camerasProvider ?? availableCameras;
      final cameras = await provider();
      if (_isDisposed || !mounted) return;

      if (cameras.isEmpty) {
        setState(() {
          _cameras = const <CameraDescription>[];
          _isInitializing = false;
          _errorMessage = 'No camera is available on this device.';
        });
        return;
      }

      _cameras = cameras;
      _cameraIndex = _preferredBackCameraIndex(cameras);
      await _initializeController(cameras[_cameraIndex]);
    } on CameraException catch (error) {
      if (_isDisposed || !mounted) return;
      setState(() {
        _isInitializing = false;
        _errorMessage = _friendlyCameraError(error);
      });
    } catch (_) {
      if (_isDisposed || !mounted) return;
      setState(() {
        _isInitializing = false;
        _errorMessage = 'Unable to open the camera. Please try again.';
      });
    }
  }

  int _preferredBackCameraIndex(List<CameraDescription> cameras) {
    final backIndex = cameras.indexWhere(
      (camera) => camera.lensDirection == CameraLensDirection.back,
    );
    return backIndex >= 0 ? backIndex : 0;
  }

  Future<void> _initializeController(CameraDescription camera) async {
    final generation = ++_initGeneration;
    final previous = _controller;
    _controller = null;
    if (previous != null) {
      await previous.dispose();
    }
    if (_isDisposed || !mounted || generation != _initGeneration) return;

    setState(() {
      _isInitializing = true;
      _errorMessage = null;
    });

    final controller = CameraController(
      camera,
      ResolutionPreset.medium,
      enableAudio: false,
    );

    try {
      await controller.initialize();
      if (_isDisposed || !mounted || generation != _initGeneration) {
        await controller.dispose();
        return;
      }

      try {
        await controller.setFlashMode(_flashMode);
      } on CameraException {
        // Some front/virtual cameras do not support flash modes.
      }

      if (_isDisposed || !mounted || generation != _initGeneration) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _isInitializing = false;
        _errorMessage = null;
      });
    } on CameraException catch (error) {
      await controller.dispose();
      if (_isDisposed || !mounted || generation != _initGeneration) return;
      setState(() {
        _isInitializing = false;
        _errorMessage = _friendlyCameraError(error);
      });
    } catch (_) {
      await controller.dispose();
      if (_isDisposed || !mounted || generation != _initGeneration) return;
      setState(() {
        _isInitializing = false;
        _errorMessage = 'Unable to initialize the camera. Please try again.';
      });
    }
  }

  String _friendlyCameraError(CameraException error) {
    final code = error.code.toLowerCase();
    if (code.contains('denied') || code.contains('permission')) {
      return 'Camera permission was denied. Please allow camera access in your device settings.';
    }
    return error.description?.isNotEmpty == true
        ? error.description!
        : 'Unable to access the camera. Please try again.';
  }

  Future<void> _toggleFlash() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    final nextMode = switch (_flashMode) {
      FlashMode.auto => FlashMode.off,
      FlashMode.off => FlashMode.torch,
      FlashMode.torch => FlashMode.auto,
      FlashMode.always => FlashMode.auto,
    };

    try {
      await controller.setFlashMode(nextMode);
      if (!mounted) return;
      setState(() => _flashMode = nextMode);
    } on CameraException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Flash is not supported on this camera.'),
        ),
      );
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _isInitializing || _isCapturing) return;
    _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    await _initializeController(_cameras[_cameraIndex]);
  }

  Future<void> _capturePhoto() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        _isCapturing ||
        controller.value.isTakingPicture) {
      return;
    }

    setState(() => _isCapturing = true);
    try {
      final file = await controller.takePicture();
      final bytes = await file.readAsBytes();
      if (_isDisposed || !mounted) return;
      setState(() {
        _capturedBytes = bytes;
        _isCapturing = false;
      });
    } on CameraException catch (error) {
      if (_isDisposed || !mounted) return;
      setState(() => _isCapturing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_friendlyCameraError(error))),
      );
    } catch (_) {
      if (_isDisposed || !mounted) return;
      setState(() => _isCapturing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not capture photo. Please try again.'),
        ),
      );
    }
  }

  void _retake() {
    setState(() => _capturedBytes = null);
  }

  void _confirm() {
    final bytes = _capturedBytes;
    if (bytes == null) return;
    Navigator.of(context).pop(
      InAppCameraResult(bytes: bytes, extension: 'jpg'),
    );
  }

  IconData get _flashIcon => switch (_flashMode) {
        FlashMode.auto => Icons.flash_auto,
        FlashMode.off => Icons.flash_off,
        FlashMode.torch => Icons.flash_on,
        FlashMode.always => Icons.flash_on,
      };

  String get _flashTooltip => switch (_flashMode) {
        FlashMode.auto => 'Flash: Auto',
        FlashMode.off => 'Flash: Off',
        FlashMode.torch => 'Flash: Torch',
        FlashMode.always => 'Flash: On',
      };

  @override
  Widget build(BuildContext context) {
    final capturedBytes = _capturedBytes;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: capturedBytes != null
            ? _buildReviewView(capturedBytes)
            : _buildCaptureView(),
      ),
    );
  }

  Widget _buildCaptureView() {
    final controller = _controller;
    final errorMessage = _errorMessage;

    if (errorMessage != null) {
      return _buildErrorView(errorMessage);
    }

    if (_isInitializing ||
        controller == null ||
        !controller.value.isInitialized) {
      return Stack(
        children: [
          const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
          _buildTopBar(showCameraControls: false),
        ],
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        Center(child: CameraPreview(controller)),
        _buildTopBar(showCameraControls: true),
        Positioned(
          left: 0,
          right: 0,
          bottom: 28,
          child: Center(
            child: Semantics(
              button: true,
              label: 'Take Photo',
              child: GestureDetector(
                onTap: _isCapturing ? null : _capturePhoto,
                child: Container(
                  width: 76,
                  height: 76,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 4),
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isCapturing ? Colors.white54 : Colors.white,
                    ),
                    child: _isCapturing
                        ? const Padding(
                            padding: EdgeInsets.all(18),
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.black,
                            ),
                          )
                        : null,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopBar({required bool showCameraControls}) {
    return Positioned(
      top: 12,
      left: 12,
      right: 12,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _CircleIconButton(
            icon: Icons.close,
            tooltip: 'Close camera',
            onPressed: () => Navigator.of(context).pop(),
          ),
          if (showCameraControls)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _CircleIconButton(
                  icon: _flashIcon,
                  tooltip: _flashTooltip,
                  onPressed: _toggleFlash,
                ),
                if (_cameras.length > 1) ...[
                  const SizedBox(width: 10),
                  _CircleIconButton(
                    icon: Icons.cameraswitch_outlined,
                    tooltip: 'Switch camera',
                    onPressed: _switchCamera,
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildReviewView(Uint8List bytes) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Center(
          child: Image.memory(
            bytes,
            fit: BoxFit.contain,
          ),
        ),
        Positioned(
          top: 12,
          left: 12,
          child: _CircleIconButton(
            icon: Icons.close,
            tooltip: 'Cancel',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: 28,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _ReviewActionButton(
                icon: Icons.refresh,
                label: 'Retake',
                backgroundColor: Colors.black54,
                borderColor: Colors.white70,
                onPressed: _retake,
              ),
              _ReviewActionButton(
                icon: Icons.check,
                label: 'Use Photo',
                backgroundColor: AppColors.primaryBlue,
                onPressed: _confirm,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildErrorView(String message) {
    return Stack(
      children: [
        _buildTopBar(showCameraControls: false),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.camera_alt_outlined,
                  color: Colors.white70,
                  size: 56,
                ),
                const SizedBox(height: 16),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Close'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black54,
      shape: const CircleBorder(),
      child: IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        icon: Icon(icon, color: Colors.white),
      ),
    );
  }
}

class _ReviewActionButton extends StatelessWidget {
  const _ReviewActionButton({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.onPressed,
    this.borderColor,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color? borderColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: backgroundColor,
          shape: CircleBorder(
            side: borderColor != null
                ? BorderSide(color: borderColor!, width: 1.5)
                : BorderSide.none,
          ),
          child: IconButton(
            onPressed: onPressed,
            tooltip: label,
            iconSize: 30,
            padding: const EdgeInsets.all(16),
            icon: Icon(icon, color: Colors.white),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
