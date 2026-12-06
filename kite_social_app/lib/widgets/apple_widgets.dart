import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/pwrzone_theme.dart';
import '../utils/wind_math.dart';

/// iOS-style frosted glass surface used for navigation bars and headers.
class FrostedBar extends StatelessWidget {
  final Widget child;
  final Color backgroundColor;
  final Border? border;
  final EdgeInsetsGeometry? padding;

  const FrostedBar({
    super.key,
    required this.child,
    required this.backgroundColor,
    this.border,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: backgroundColor,
            border: border,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Apple-style sliding segmented control with animated pill highlight.
class AppleSegmentedControl extends StatelessWidget {
  final List<String> options;
  final int activeIndex;
  final ValueChanged<int> onChanged;

  const AppleSegmentedControl({
    super.key,
    required this.options,
    required this.activeIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final pz = context.pz;
    final count = options.length;
    final safeIdx = activeIndex.clamp(0, count - 1);
    final alignmentX = count <= 1 ? 0.0 : -1.0 + (2.0 * safeIdx / (count - 1));

    return Container(
      height: 36,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: pz.segBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            alignment: Alignment(alignmentX, 0),
            child: FractionallySizedBox(
              widthFactor: 1 / count,
              heightFactor: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: pz.segPill,
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1F000000),
                      blurRadius: 3,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: List.generate(count, (i) {
              final selected = i == safeIdx;
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(i),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          options[i],
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected ? pz.text : pz.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

/// Role-aware avatar: rounded square gold for official clubs, circular accent for riders.
class RoleAvatar extends StatelessWidget {
  final String initials;
  final String badgeType; // none | pro | club
  final double size;

  const RoleAvatar({
    super.key,
    required this.initials,
    this.badgeType = 'none',
    this.size = 36,
  });

  @override
  Widget build(BuildContext context) {
    final pz = context.pz;
    final isClub = badgeType == 'club';
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isClub ? pz.goldSoft : pz.accentSoft,
        borderRadius: BorderRadius.circular(isClub ? 12 : size / 2),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          fontSize: size * 0.34,
          fontWeight: FontWeight.w700,
          color: isClub ? pz.gold : pz.accent,
        ),
      ),
    );
  }
}

/// Verification badge: gold rounded square for clubs, blue circle for pros.
class RoleBadge extends StatelessWidget {
  final String badgeType; // none | pro | club
  final double size;

  const RoleBadge({
    super.key,
    required this.badgeType,
    this.size = 16,
  });

  @override
  Widget build(BuildContext context) {
    final pz = context.pz;
    if (badgeType == 'club') {
      return Tooltip(
        message: 'Официален клуб',
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: pz.gold,
            borderRadius: BorderRadius.circular(4),
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.check_rounded,
            size: size * 0.72,
            color: Colors.black,
          ),
        ),
      );
    }
    if (badgeType == 'pro') {
      return Tooltip(
        message: 'Верифициран Про карач',
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: pz.accent,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.check_rounded,
            size: size * 0.72,
            color: Colors.white,
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

/// Meteorological wind direction arrow pointing downwind.
class WindDirectionArrow extends StatelessWidget {
  final double flowDeg;
  final Color color;
  final double size;

  const WindDirectionArrow({
    super.key,
    required this.flowDeg,
    required this.color,
    this.size = 14,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: WindMath.flowRotRad(flowDeg),
      child: Icon(
        Icons.south_rounded,
        size: size,
        color: color,
      ),
    );
  }
}

/// High-contrast offshore wind safety warning banner.
class OffshoreWarningBanner extends StatelessWidget {
  final String currentDir;
  final List<String> allowedDirs;

  const OffshoreWarningBanner({
    super.key,
    required this.currentDir,
    required this.allowedDirs,
  });

  @override
  Widget build(BuildContext context) {
    final pz = context.pz;
    final dirList = allowedDirs.isEmpty ? 'подходящ вятър' : allowedDirs.join(', ');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: pz.red.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(Icons.warning_amber_rounded, size: 16, color: pz.red),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: TextStyle(fontSize: 12, height: 1.35, color: pz.red),
                children: [
                  TextSpan(
                    text: 'Неподходяща посока: $currentDir. ',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(
                    text:
                        'Спотът работи при $dirList. Възможен офшор — не влизай без лодка.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact knots scale legend for forecast headers/footers.
class WindScaleLegend extends StatelessWidget {
  const WindScaleLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final pz = context.pz;
    final pal = windLegendColors(pz.brightness);

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < windSpeedSteps.length; i++)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: pal[i + 1],
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '${windSpeedSteps[i]}+',
                style: TextStyle(fontSize: 10, color: pz.textSecondary),
              ),
            ],
          ),
        Text(
          'kts',
          style: TextStyle(fontSize: 10, color: pz.textSecondary),
        ),
      ],
    );
  }
}
