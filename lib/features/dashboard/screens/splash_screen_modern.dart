import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:math' as math;
import '../../../app/theme/colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/icon_generator.dart';
import '../../../features/authentication/providers/auth_provider.dart';

/// Modern Splash Screen for TuckPro
/// Shows loading animation with app branding
class ModernSplashScreen extends ConsumerStatefulWidget {
  const ModernSplashScreen({super.key});

  @override
  ConsumerState<ModernSplashScreen> createState() => _ModernSplashScreenState();
}

class _ModernSplashScreenState extends ConsumerState<ModernSplashScreen> {
  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) {
        final authState = ref.watch(authStateProvider);

        return authState.when(
          data: (user) {
            // Auth state is loaded
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                if (user != null) {
                  // User is logged in - navigate to appropriate dashboard
                  final destination = user.isOwner ? '/dashboard' : '/employee-dashboard';
                  Navigator.of(context).pushReplacementNamed(destination);
                } else {
                  // No user logged in - go to login
                  Navigator.of(context).pushReplacementNamed('/login');
                }
              }
            });
            // Show splash while navigating
            return _buildSplashScreen();
          },
          loading: () {
            // Still loading auth state - show splash with loading indicator
            return _buildSplashScreen();
          },
          error: (error, stackTrace) {
            // On error, navigate to login after a delay
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                Navigator.of(context).pushReplacementNamed('/login');
              }
            });
            return _buildSplashScreen();
          },
        );
      },
    );
  }

  Widget _buildSplashScreen() {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Animated gradient background
          _buildAnimatedBackground(),
          // Animated particles
          _buildFloatingParticles(),
          // Main splash content
          const Center(child: _SplashLoadingScreen()),
        ],
      ),
    );
  }

  Widget _buildAnimatedBackground() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary.withValues(alpha: 0.1),
            AppColors.success.withValues(alpha: 0.08),
            AppColors.info.withValues(alpha: 0.06),
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
    );
  }

  Widget _buildFloatingParticles() {
    return Stack(
      children: List.generate(8, (index) {
        final randomX = (index % 3) * 0.3 + 0.1;
        final randomY = (index ~/ 3) * 0.4 + 0.1;
        final delay = (index * 0.1) % 1.0;

        return Positioned(
          left: MediaQuery.of(context).size.width * randomX,
          top: MediaQuery.of(context).size.height * randomY,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: Duration(seconds: 3 + (index % 2)),
            builder: (context, value, child) {
              return Opacity(
                opacity: (math.sin(value * math.pi * 2 + delay) * 0.5 + 0.5) *
                    0.3,
                child: child,
              );
            },
            child: Container(
              width: 15 + (index % 3) * 10.0,
              height: 15 + (index % 3) * 10.0,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: [
                  AppColors.primary,
                  AppColors.success,
                  AppColors.info,
                ][index % 3],
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// Splash loading screen with modern design
class _SplashLoadingScreen extends StatefulWidget {
  const _SplashLoadingScreen();

  @override
  State<_SplashLoadingScreen> createState() => _SplashLoadingScreenState();
}

class _SplashLoadingScreenState extends State<_SplashLoadingScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _textController;
  late AnimationController _progressController;
  late AnimationController _glowController;
  late AnimationController _rotateController;

  @override
  void initState() {
    super.initState();
    // Logo scale and glow animation
    _logoController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);

    // Text fade and slide animation
    _textController = AnimationController(
      duration: const Duration(milliseconds: 1800),
      vsync: this,
    )..forward();

    // Progress animation
    _progressController = AnimationController(
      duration: const Duration(milliseconds: 2500),
      vsync: this,
    )..repeat();

    // Glow effect animation
    _glowController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    // Rotate animation
    _rotateController = AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _logoController.dispose();
    _textController.dispose();
    _progressController.dispose();
    _glowController.dispose();
    _rotateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Animated logo with glow effect
                _buildAnimatedLogoWithGlow(),
                const SizedBox(height: 48),

                // App name with animation
                _buildAppNameAnimation(),
                const SizedBox(height: 12),

                // Tagline with gradient
                _buildTagline(),
                const SizedBox(height: 72),

                // Animated progress indicator
                _buildAdvancedProgress(),
                const SizedBox(height: 24),

                // Loading text with animation
                _buildLoadingText(),
                const SizedBox(height: 72),

                // Footer info
                _buildFooterInfo(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedLogoWithGlow() {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Glow background
        ScaleTransition(
          scale: Tween<double>(begin: 0.8, end: 1.2).animate(
            CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
          ),
          child: Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(
                alpha: (math.sin(_glowController.value * math.pi * 2) * 0.2 +
                        0.2)
                    .toDouble(),
              ),
            ),
          ),
        ),
        // Rotating ring
        RotationTransition(
          turns: _rotateController,
          child: Container(
            width: 150,
            height: 150,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.success.withValues(alpha: 0.3),
                width: 2,
              ),
            ),
          ),
        ),
        // Main logo - display the shopping cart icon
        ScaleTransition(
          scale: Tween<double>(begin: 0.9, end: 1.05).animate(
            CurvedAnimation(parent: _logoController, curve: Curves.easeInOut),
          ),
          child: TuckProIconGenerator.buildTuckProIcon(
            size: 130,
            primaryColor: AppColors.primary,
            accentColor: AppColors.warning,
          ),
        ),
      ],
    );
  }

  Widget _buildAppNameAnimation() {
    return FadeTransition(
      opacity: Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _textController, curve: Curves.easeInOut),
      ),
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
            .animate(
          CurvedAnimation(parent: _textController, curve: Curves.easeOut),
        ),
        child: ShaderMask(
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.primary,
              AppColors.success,
            ],
          ).createShader(bounds),
          child: Text(
            'TuckPro',
            style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                  shadows: [
                    Shadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
          ),
        ),
      ),
    );
  }

  Widget _buildTagline() {
    return FadeTransition(
      opacity: Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(
          parent: _textController,
          curve: const Interval(0.2, 1.0, curve: Curves.easeInOut),
        ),
      ),
      child: Text(
        'Professional Grocery Store Management',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
              height: 1.5,
            ),
      ),
    );
  }

  Widget _buildAdvancedProgress() {
    return Column(
      children: [
        // Circular progress with rotating segments
        SizedBox(
          width: 80,
          height: 80,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Background circle
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.gray100,
                ),
              ),
              // Animated progress ring
              RotationTransition(
                turns: _progressController,
                child: CustomPaint(
                  size: const Size(80, 80),
                  painter: CircularProgressPainter(
                    colors: [
                      AppColors.primary,
                      AppColors.success,
                      AppColors.info,
                    ],
                  ),
                ),
              ),
              // Center dot
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.white,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    '${(_progressController.value * 100).toInt()}%',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingText() {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.4, end: 1).animate(
        CurvedAnimation(parent: _progressController, curve: Curves.easeInOut),
      ),
      child: Text(
        'Initializing TuckPro...',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
      ),
    );
  }

  Widget _buildFooterInfo(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(
          parent: _textController,
          curve: const Interval(0.4, 1.0, curve: Curves.easeInOut),
        ),
      ),
      child: Column(
        children: [
          Container(
            height: 1.5,
            width: 60,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withValues(alpha: 0),
                  AppColors.primary,
                  AppColors.primary.withValues(alpha: 0),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.shield_outlined,
                size: 14,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Text(
                'Secure & Reliable • v${AppConstants.appVersion}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Custom painter for circular progress
class CircularProgressPainter extends CustomPainter {
  final List<Color> colors;

  CircularProgressPainter({required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;

    final paint = Paint()
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Draw multiple colored segments
    for (int i = 0; i < 3; i++) {
      paint.color = colors[i];
      final startAngle = (i * 120) * math.pi / 180;
      final sweepAngle = 60 * math.pi / 180;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(CircularProgressPainter oldDelegate) => false;
}
