import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/mqtt_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'home_screen.dart';

/// Layar loading saat app dibuka. Menyiapkan font, gambar, dan koneksi
/// server sambil menampilkan animasi, lalu pindah langsung ke beranda.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.connectServer = true});

  /// Matikan di widget test supaya tidak membuka koneksi jaringan asli.
  final bool connectServer;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  /// Splash tampil singkat (800ms) agar transisi masuk cepat & mulus.
  static const _minDuration = Duration(milliseconds: 800);

  late final AnimationController _intro =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();
  late final CurvedAnimation _fade = CurvedAnimation(parent: _intro, curve: Curves.easeOut);
  late final CurvedAnimation _pop = CurvedAnimation(parent: _intro, curve: Curves.easeOutBack);
  late final Animation<double> _scaleAnim = Tween(begin: 0.6, end: 1.0).animate(_pop);
  late final Animation<Offset> _slideAnim =
      Tween(begin: const Offset(0, 0.3), end: Offset.zero).animate(_fade);

  static const _steps = [
    'Memuat gambar kebun...',
    'Menghubungkan ke server...',
    'Siap!',
  ];
  static const _waveOffsets = [0.0, 0.5];
  int _step = 0;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // precacheImage butuh context, jadi mulai di sini (sekali saja).
    if (!_started) {
      _started = true;
      _boot();
    }
  }

  Future<void> _boot() async {
    final minWait = Future<void>.delayed(_minDuration);

    // 1. Gambar logo app (decode sesuai ukuran tampil 88dp agar hemat RAM & CPU).
    if (mounted) {
      final px = (88 * MediaQuery.devicePixelRatioOf(context)).ceil();
      await precacheImage(
        ResizeImage(const AssetImage(FloraLogo.asset), width: px),
        context,
      );
    }
    _next();

    // 2. Hubungkan ke server di latar belakang jika diminta
    if (widget.connectServer) {
      unawaited(MqttService.instance.connect());
    }
    _next();

    await minWait;
    if (!mounted) return;
    _pulse.stop();
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 600),
      pageBuilder: (_, _, _) =>
          HomeScreen(zones: MqttService.instance.savedZones ?? HomeScreen.defaultZones),
      transitionsBuilder: (_, anim, _, child) =>
          FadeTransition(opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut), child: child),
    ));
  }

  void _next() {
    if (mounted) setState(() => _step = math.min(_step + 1, _steps.length - 1));
  }

  @override
  void dispose() {
    _fade.dispose();
    _pop.dispose();
    _intro.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Aksen cahaya lembut di sudut, bersih dan senada dengan desain app (di-cache dengan RepaintBoundary).
          const Positioned(
            top: -80,
            right: -80,
            child: RepaintBoundary(child: _Glow(size: 260, color: Color(0x66BDECB7))),
          ),
          const Positioned(
            bottom: -100,
            left: -90,
            child: RepaintBoundary(child: _Glow(size: 300, color: Color(0x4DBCF0AE))),
          ),
          SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 3),
                ScaleTransition(
                  scale: _scaleAnim,
                  child: FadeTransition(opacity: _fade, child: RepaintBoundary(child: _logo())),
                ),
                const SizedBox(height: 24),
                FadeTransition(
                  opacity: _fade,
                  child: SlideTransition(
                    position: _slideAnim,
                    child: Column(children: [
                      Text(
                        'FloraPulse',
                        style: AppText.jakarta(
                          30,
                          weight: FontWeight.w700,
                          color: AppColors.primary,
                          spacing: -0.6,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Kebun Pintar, Siram Otomatis',
                        style: AppText.inter(
                          13,
                          color: AppColors.secondary,
                          spacing: 0.2,
                        ),
                      ),
                    ]),
                  ),
                ),
                const Spacer(flex: 3),
                RepaintBoundary(child: _progress()),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _logo() {
    return SizedBox(
      width: 140,
      height: 140,
      child: AnimatedBuilder(
        animation: _pulse,
        child: const RepaintBoundary(child: FloraLogo(size: 88, onDark: false, shadow: false)),
        builder: (context, logoChild) {
          return Stack(
            alignment: Alignment.center,
            children: [
              // Gelombang halus pastel tanpa membebani GPU.
              for (final offset in _waveOffsets) _buildWave(offset),
              ?logoChild,
            ],
          );
        },
      ),
    );
  }

  Widget _buildWave(double offset) {
    final t = (_pulse.value + offset) % 1.0;
    return Transform.scale(
      scale: 0.7 + 0.35 * t,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.accent.withValues(alpha: (1 - t) * 0.4),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }

  Widget _progress() {
    final value = (_step + 1) / _steps.length;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 64),
      child: Column(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: value),
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOut,
            builder: (context, v, _) => LinearProgressIndicator(
              value: v,
              minHeight: 5,
              backgroundColor: AppColors.containerHigh,
              valueColor: const AlwaysStoppedAnimation(AppColors.primarySoft),
            ),
          ),
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          switchInCurve: const Interval(0.5, 1),
          switchOutCurve: const Interval(0.5, 1),
          child: Text(
            _steps[_step],
            key: ValueKey(_step),
            style: AppText.inter(
              12,
              color: AppColors.onSurfaceVariant,
              spacing: 0.15,
            ),
          ),
        ),
      ]),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
      ),
    );
  }
}
