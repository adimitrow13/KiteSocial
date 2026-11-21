import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/pwrzone_theme.dart';

/// Shared date/time formatting helpers without any Unicode emojis.
class PwrDateUtils {
  PwrDateUtils._();

  static String relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Сега';
    if (diff.inMinutes < 60) return 'преди ${diff.inMinutes} мин';
    if (diff.inHours < 24) return 'преди ${diff.inHours} ч';
    if (diff.inDays < 7) return 'преди ${diff.inDays} д';
    return DateFormat('dd.MM.yyyy').format(dt);
  }

  static String shortDate(DateTime dt) => DateFormat('dd.MM.yyyy').format(dt);
  static String timeOnly(DateTime dt) => DateFormat('HH:mm').format(dt);
}

/// Brand mark rendering separate 'PWR' and 'ZONE' Text spans cleanly.
class PwrZoneBrandMark extends StatelessWidget {
  final double fontSize;
  final bool showIcon;

  const PwrZoneBrandMark({
    super.key,
    this.fontSize = 18,
    this.showIcon = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showIcon) ...[
          Container(
            width: fontSize + 12,
            height: fontSize + 12,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [PwrZoneColors.primaryCyan, PwrZoneColors.oceanBlue],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.air,
              size: fontSize,
              color: PwrZoneColors.scaffoldBg,
            ),
          ),
          const SizedBox(width: 8),
        ],
        Text(
          'PWR',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
            color: PwrZoneColors.textPrimary,
          ),
        ),
        Text(
          'ZONE',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
            color: PwrZoneColors.primaryCyan,
          ),
        ),
      ],
    );
  }
}

/// Circular avatar with fallback initials.
class UserAvatar extends StatelessWidget {
  final String? avatarUrl;
  final String fallbackName;
  final double radius;
  final Color accentColor;

  const UserAvatar({
    super.key,
    this.avatarUrl,
    required this.fallbackName,
    this.radius = 20,
    this.accentColor = PwrZoneColors.oceanBlue,
  });

  @override
  Widget build(BuildContext context) {
    final initial = fallbackName.trim().isNotEmpty
        ? fallbackName.trim()[0].toUpperCase()
        : 'K';
    final hasValidUrl =
        avatarUrl != null &&
        avatarUrl!.trim().isNotEmpty &&
        avatarUrl!.startsWith('http');

    return CircleAvatar(
      radius: radius,
      backgroundColor: accentColor.withValues(alpha: 0.22),
      foregroundImage: hasValidUrl ? NetworkImage(avatarUrl!) : null,
      onForegroundImageError: hasValidUrl ? (_, __) {} : null,
      child: Text(
        initial,
        style: TextStyle(
          color: PwrZoneColors.primaryCyan,
          fontWeight: FontWeight.w700,
          fontSize: radius * 0.85,
        ),
      ),
    );
  }
}

/// Verified badge pill for official spot clubs and sellers.
class VerifiedClubBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;

  const VerifiedClubBadge({
    super.key,
    required this.label,
    this.color = PwrZoneColors.verifiedEmerald,
    this.icon = Icons.verified,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Styled Midnight Ocean card container.
class PwrCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? borderColor;

  const PwrCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: borderColor ?? PwrZoneColors.border),
    );

    return Material(
      color: PwrZoneColors.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap != null
          ? InkWell(
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            )
          : Padding(padding: padding, child: child),
    );
  }
}

/// Status or error banner without any animations.
class StatusBanner extends StatelessWidget {
  final String message;
  final Color color;
  final IconData icon;

  const StatusBanner({
    super.key,
    required this.message,
    this.color = PwrZoneColors.errorRose,
    this.icon = Icons.error_outline,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: color == PwrZoneColors.errorRose
                    ? PwrZoneColors.textPrimary
                    : color,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable empty state placeholder.
class EmptyStateView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: PwrZoneColors.surfaceElevated,
                shape: BoxShape.circle,
                border: Border.all(color: PwrZoneColors.border),
              ),
              child: Icon(icon, size: 32, color: PwrZoneColors.primaryCyan),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: PwrZoneColors.textPrimary,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: PwrZoneColors.textMuted,
                ),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

/// Network image preview with clean placeholder fallback on error.
class PwrMediaPreview extends StatelessWidget {
  final String url;
  final double height;
  final BorderRadius? borderRadius;

  const PwrMediaPreview({
    super.key,
    required this.url,
    this.height = 190,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(12);
    return ClipRRect(
      borderRadius: radius,
      child: Container(
        height: height,
        width: double.infinity,
        color: PwrZoneColors.surfaceElevated,
        child: Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.image_outlined,
                    size: 32,
                    color: PwrZoneColors.textSubtle,
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Медията не може да бъде заредена',
                    style: TextStyle(
                      fontSize: 12,
                      color: PwrZoneColors.textSubtle,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
