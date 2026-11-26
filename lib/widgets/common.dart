import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Tombol utama bulat penuh.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leading,
    this.trailing,
    this.height = 48,
    this.color = AppColors.primary,
    this.fontSize = 14,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? leading;
  final IconData? trailing;
  final double height;
  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        boxShadow: onPressed == null ? null : AppShadows.card,
      ),
      child: Material(
        color: onPressed == null ? color.withValues(alpha: 0.5) : color,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            height: height,
            width: double.infinity,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (leading != null) ...[
                  Icon(leading, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                ],
                Text(
                  label,
                  style: AppText.jakarta(
                    fontSize,
                    color: Colors.white,
                    height: 20,
                    spacing: fontSize * 0.01,
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  Icon(trailing, color: Colors.white, size: 16),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu putih standar.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 12,
    this.shadow = AppShadows.soft,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final List<BoxShadow> shadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: shadow,
      ),
      child: child,
    );
  }
}

/// Pill status online / offline / sistem normal.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.ok,
  });

  final String label;
  final bool ok;

  static const _danger = Color(0xFFB3261E);
  static const _dangerSoft = Color(0xFFFFDAD6);

  @override
  Widget build(BuildContext context) {
    final fg = ok ? AppColors.secondaryText : _danger;
    final bg = ok ? AppColors.accent : _dangerSoft;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppText.jakarta(
          11,
          weight: FontWeight.w700,
          color: fg,
          height: 14,
          spacing: 0.44,
        ),
      ),
    );
  }
}

/// Header bagian/section dengan ikon kotak, judul, dan subtitle.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.containerHigh,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            size: 18,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppText.jakarta(18, height: 22.5, spacing: -0.18, weight: FontWeight.w700),
              ),
              Text(
                subtitle,
                style: AppText.inter(12, height: 18, color: AppColors.secondaryText),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Lingkaran ikon berwarna.
class IconCircle extends StatelessWidget {
  const IconCircle({
    super.key,
    required this.icon,
    this.size = 40,
    this.iconSize = 20,
    this.color = AppColors.accent,
    this.iconColor = AppColors.primary,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final Color color;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Icon(icon, size: iconSize, color: iconColor),
    );
  }
}

/// Lingkaran cahaya lembut dekoratif.
/// Pakai gradien radial (murah), bukan filter blur (mahal di HP lemah).
class GlowBlob extends StatelessWidget {
  const GlowBlob({
    super.key,
    required this.size,
    required this.color,
    this.blur = 20,
  });

  final double size;
  final Color color;

  /// Seberapa lebar tepi memudar, mirip radius blur.
  final double blur;

  @override
  Widget build(BuildContext context) {
    final full = size + blur * 2;
    final solid = (size / 2 - blur) / (full / 2);
    return SizedBox(
      width: size,
      height: size,
      child: OverflowBox(
        maxWidth: full,
        maxHeight: full,
        child: Container(
          width: full,
          height: full,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [color, color, color.withValues(alpha: 0)],
              stops: [0, solid.clamp(0.0, 0.9), 1],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kotak tips hijau muda.
class TipBox extends StatelessWidget {
  const TipBox({
    super.key,
    required this.text,
    this.icon = Icons.tips_and_updates_outlined,
    this.color = AppColors.container,
    this.padding = const EdgeInsets.all(16),
    this.radius = 12,
  });

  final InlineSpan text;
  final double radius;
  final IconData icon;
  final Color color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              text,
              style: AppText.inter(12, height: 18, spacing: 0.12),
            ),
          ),
        ],
      ),
    );
  }
}

void showSnack(
  BuildContext context,
  String message, {
  IconData icon = Icons.info_outline_rounded,
  Duration duration = const Duration(milliseconds: 2600),
  String? actionLabel,
  VoidCallback? onAction,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        elevation: 4,
        duration: duration,
        // Margin 10px: Scaffold otomatis menaruhnya pas tepat di atas bilah navigasi bawah.
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        backgroundColor: const Color(0xFF1E281F),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0x33BDECB7), width: 1),
        ),
        content: Row(
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: const BoxDecoration(
                color: Color(0x29BDECB7),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 15, color: AppColors.accent),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: AppText.jakarta(
                  12.5,
                  weight: FontWeight.w600,
                  color: Colors.white,
                  height: 16,
                ),
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  onAction();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0x44BDECB7)),
                  ),
                  child: Text(
                    actionLabel,
                    style: AppText.jakarta(
                      11,
                      weight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
}

/// Logo FloraPulse (tetes air + daun + detak).
/// [onDark] = true untuk latar gelap: logo ditaruh di lingkaran terang
/// supaya hijaunya tetap kelihatan.
class FloraLogo extends StatelessWidget {
  const FloraLogo({
    super.key,
    this.size = 40,
    this.onDark = false,
    this.shadow = false,
  });

  static const asset = 'assets/images/logo.png';

  final double size;
  final bool onDark;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    // Decode logo seukuran tampilnya saja, bukan 1024px penuh: hemat memori.
    final px = (size * MediaQuery.devicePixelRatioOf(context)).ceil();
    final image = Image.asset(
      asset,
      width: size,
      height: size,
      cacheWidth: px,
      filterQuality: FilterQuality.medium,
    );
    if (!onDark && !shadow) return image;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.17),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.background,
        boxShadow: shadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: size * 0.26,
                  offset: Offset(0, size * 0.09),
                ),
              ]
            : null,
      ),
      child: Image.asset(
        asset,
        cacheWidth: px,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}
