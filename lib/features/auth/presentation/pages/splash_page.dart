import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/ui_scale.dart';
import '../../../../routes/app_routes.dart';
import '../controllers/auth_controller.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late AnimationController _progressController;
  VideoPlayerController? _videoController;
  Future<void>? _videoInitialization;
  final _videoDoneCompleter = Completer<void>();

  static const String _splashVideoAsset = 'assets/videos/upscaled-video.mp4';
  static const String _splashFallbackImage =
      'assets/images/Loading_Screen_1.png';
  static const Duration _fixedSplashDuration = Duration(seconds: 5);

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: AppConstants.splashDuration,
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeInOut),
      ),
    );

    _progressController = AnimationController(
      duration: _fixedSplashDuration,
      vsync: this,
    )..forward();

    _videoController = VideoPlayerController.asset(_splashVideoAsset);
    _videoInitialization = _videoController!.initialize().then((_) {
      _videoController!
        ..setLooping(false)
        ..setVolume(0)
        ..play();
      _videoController!.addListener(_handleVideoProgress);
      if (mounted) setState(() {});
    }).catchError((_) {
      if (!_videoDoneCompleter.isCompleted) {
        _videoDoneCompleter.complete();
      }
    });

    Future.delayed(_fixedSplashDuration, () {
      if (!_videoDoneCompleter.isCompleted) {
        _videoDoneCompleter.complete();
      }
    });

    _animationController.forward();
    _navigateToNextScreen();
  }

  @override
  void dispose() {
    _videoController?.removeListener(_handleVideoProgress);
    _videoController?.dispose();
    _progressController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _handleVideoProgress() {
    final controller = _videoController;
    if (controller == null || !controller.value.isInitialized) return;
    final position = controller.value.position;
    final duration = controller.value.duration;
    if (duration != Duration.zero && position >= duration) {
      controller.pause();
      controller.seekTo(duration);
    }
  }

  void _navigateToNextScreen() async {
    final authController = Get.put(AuthController(), permanent: true);

    final authFuture = () async {
      await Future.delayed(const Duration(milliseconds: 500));
      await authController.checkFirstTime();
      await authController.checkLoginStatus();
      final shouldAutoLogin = await authController.shouldAutoLogin();
      final hasFirebaseSession = FirebaseAuth.instance.currentUser != null;
      final isLoggedIn =
          shouldAutoLogin ||
          authController.isLoggedIn.value ||
          hasFirebaseSession;
      return {
        'isFirstTime': authController.isFirstTime.value,
        'isLoggedIn': isLoggedIn,
      };
    }();

    final results = await Future.wait<dynamic>([
      _videoDoneCompleter.future,
      authFuture,
    ]);

    final authResult = results[1] as Map<String, bool>;
    final isFirstTime = authResult['isFirstTime'] ?? false;
    final isLoggedIn = authResult['isLoggedIn'] ?? false;

    if (isFirstTime) {
      await authController.setFirstTimeCompleted();
      Get.offAllNamed(AppRoutes.auth);
    } else if (isLoggedIn) {
      Get.offAllNamed(AppRoutes.home);
    } else {
      Get.offAllNamed(AppRoutes.auth);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          _buildVideoBackground(),
          SafeArea(child: _buildLoadingOverlay()),
        ],
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Align(
      alignment: Alignment.bottomCenter,
      child: AnimatedBuilder(
        animation: _fadeAnimation,
        builder: (context, child) {
          return FadeTransition(
            opacity: _fadeAnimation,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                UiScale.s(50),
                0,
                UiScale.s(50),
                UiScale.s(185),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Initiating in your journey...',
                    style: TextStyle(
                      fontSize: UiScale.s(14),
                      color: Colors.white.withOpacity(0.85),
                      letterSpacing: 0.6,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: UiScale.s(10)),
                  AnimatedBuilder(
                    animation: _progressController,
                    builder: (context, child) {
                      return _buildProgressBar(_progressController.value);
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProgressBar(double progress) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: UiScale.s(200)),
        child: Container(
          width: double.infinity,
          height: UiScale.s(3),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.22),
            borderRadius: BorderRadius.circular(UiScale.s(2)),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: progress,
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF8B5CF6),
                    Color(0xFFE879F9),
                    Color(0xFFFFFFFF),
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(UiScale.s(2)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFB794F4).withOpacity(0.55),
                    blurRadius: UiScale.s(8),
                    spreadRadius: UiScale.s(1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVideoBackground() {
    final controller = _videoController;
    if (controller == null) {
      return _buildFallbackImage();
    }

    return FutureBuilder<void>(
      future: _videoInitialization,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            controller.value.isInitialized) {
          final size = controller.value.size;
          if (size.width > 0 && size.height > 0) {
            return FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: size.width,
                height: size.height,
                child: VideoPlayer(controller),
              ),
            );
          }
        }

        if (snapshot.hasError) {
          return _buildFallbackImage();
        }

        return _buildFallbackImage();
      },
    );
  }

  Widget _buildFallbackImage() {
    return Image.asset(
      _splashFallbackImage,
      fit: BoxFit.cover,
    );
  }
}

