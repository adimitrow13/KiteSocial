import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../utils/wind_math.dart';
import '../widgets/apple_widgets.dart';

/// Unified Apple x Windfinder forecast module with interactive Wind Map canvas,
/// optional 1-minute live VTMIS station telemetry, and 6-slot hourly superforecast.
class WindMapCard extends StatefulWidget {
  final Spot spot;

  const WindMapCard({super.key, required this.spot});

  @override
  State<WindMapCard> createState() => _WindMapCardState();
}

class _WindMapCardState extends State<WindMapCard> {
  final AppState _state = AppState();
  int _dayIdx = 0;
  int _hourIdx = 2;

  @override
  Widget build(BuildContext context) {
    final pz = context.pz;
    final spot = widget.spot;
    final forecast = _state.getForecastForSpot(spot);
    final vtmis = _state.getVtmisForSpot(spot) ?? forecast.liveStation;
    final days = forecast.days;
    if (days.isEmpty) return const SizedBox.shrink();

    final safeDayIdx = _dayIdx.clamp(0, days.length - 1);
    final day = days[safeDayIdx];
    final slots = day.slots;
    if (slots.isEmpty) return const SizedBox.shrink();

    final safeHourIdx = _hourIdx.clamp(0, slots.length - 1);
    final activeSlot = slots[safeHourIdx];
    final accentCol = windColor(activeSlot.kts.toDouble(), pz.brightness);
    final chipBg = pz.isDark
        ? const Color(0xB8121418)
        : const Color(0xD1FFFFFF);

    return Container(
      decoration: BoxDecoration(
        color: pz.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: pz.hairline, width: 0.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Wind Map Canvas
          SizedBox(
            height: 152,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        pz.isDark
                            ? const Color(0xEB0A1C30)
                            : const Color(0xF2DBEEFF),
                        windSoftBg(activeSlot.kts.toDouble(), pz.brightness),
                      ],
                    ),
                  ),
                ),
                CustomPaint(
                  painter: _WindMapPainter(
                    isDark: pz.isDark,
                    isInland: forecast.isInland,
                    arrowColor: accentCol,
                    flowDeg: activeSlot.flowDeg,
                  ),
                ),
                // Top Overlay: Spot/Dir/Hour + Day Switcher
                Positioned(
                  top: 10,
                  left: 12,
                  right: 12,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: chipBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text.rich(
                          TextSpan(
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: pz.text,
                            ),
                            children: [
                              TextSpan(text: '${spot.shortName}  '),
                              TextSpan(
                                text:
                                    '${activeSlot.dir} · ${activeSlot.hourLabel}',
                                style: TextStyle(color: accentCol),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: chipBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(days.length, (i) {
                            final selected = i == safeDayIdx;
                            return GestureDetector(
                              onTap: () => setState(() => _dayIdx = i),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? pz.accent
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  days[i].label,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: selected
                                        ? Colors.white
                                        : pz.textSecondary,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
                // Bottom Overlay: Speed/Gusts/Wave + Kite recommendation
                Positioned(
                  bottom: 10,
                  left: 12,
                  right: 12,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: chipBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '${activeSlot.kts}',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                height: 1.0,
                                color: accentCol,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'kts',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: pz.text,
                              ),
                            ),
                            Text(
                              ' · пориви ${activeSlot.gustKts} · ${activeSlot.waveMeters}m',
                              style: TextStyle(
                                fontSize: 11,
                                color: pz.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: chipBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text.rich(
                          TextSpan(
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: pz.text,
                            ),
                            children: [
                              const TextSpan(text: 'Кайт '),
                              TextSpan(
                                text: WindMath.recommendedKiteLabel(
                                  activeSlot.kts.toDouble(),
                                ),
                                style: TextStyle(color: accentCol),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 0.5, color: pz.hairline),

          // Live 1-Minute VTMIS Station Telemetry or Fallback Info
          if (vtmis != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: pz.green,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                vtmis.station,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: pz.text,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '· ${vtmis.updatedAt} · на 1 мин',
                              style: TextStyle(
                                fontSize: 11,
                                color: pz.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      InkWell(
                        onTap: () async {
                          await _state.refreshVtmisStations();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('VTMIS обновен (1-мин замер)'),
                              ),
                            );
                          }
                        },
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: pz.accentSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Обнови',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: pz.accent,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _VtmisStat(
                          label: 'Вятър',
                          primary: '${vtmis.kts.toStringAsFixed(1)} kts',
                          primaryColor: windColor(vtmis.kts, pz.brightness),
                          secondary: '${vtmis.ms.toStringAsFixed(1)} m/s',
                        ),
                      ),
                      Expanded(
                        child: _VtmisStat(
                          label: 'Пориви',
                          primary: '${vtmis.gustKts.toStringAsFixed(1)} kts',
                          secondary: 'макс',
                        ),
                      ),
                      Expanded(
                        child: _VtmisStat(
                          label: 'Посока',
                          primary: vtmis.direction,
                          secondary: '${vtmis.headingDeg}°',
                        ),
                      ),
                      Expanded(
                        child: _VtmisStat(
                          label: 'Налягане',
                          primary: '${vtmis.pressureHpa} hPa',
                          secondary: '${vtmis.temperatureC.toStringAsFixed(0)}°C',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Text(
                spot.country == 'България'
                    ? 'Източник: моделна прогноза (вътрешен водоем без морска VTMIS станция)'
                    : 'Източник: моделна прогноза (VTMIS покрива само БГ Черноморие)',
                style: TextStyle(fontSize: 11, color: pz.textSecondary),
              ),
            ),

          Divider(height: 0.5, color: pz.hairline),

          // 6-column Hourly Superforecast
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 8),
            child: Row(
              children: List.generate(slots.length, (i) {
                final slot = slots[i];
                final col = windColor(slot.kts.toDouble(), pz.brightness);
                final isSel = i == safeHourIdx;
                final barH = (slot.kts / 32.0 * 34.0).clamp(10.0, 34.0);

                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _hourIdx = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isSel
                            ? windSoftBg(slot.kts.toDouble(), pz.brightness)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSel ? col : Colors.transparent,
                          width: 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            slot.hourLabel,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: isSel ? pz.text : pz.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          SizedBox(
                            height: 36,
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                width: 12,
                                height: barH,
                                decoration: BoxDecoration(
                                  color: col,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(3),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${slot.kts}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              height: 1.0,
                              color: col,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${slot.gustKts}',
                            style: TextStyle(
                              fontSize: 10,
                              height: 1.0,
                              color: pz.textMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          WindDirectionArrow(
                            flowDeg: slot.flowDeg,
                            color: col,
                            size: 13,
                          ),
                          Text(
                            slot.dir,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: pz.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${slot.waveMeters}m · ${slot.temperatureC}°',
                            style: TextStyle(
                              fontSize: 8.5,
                              color: pz.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: Text(
              'Стрелките сочат накъде духа вятърът.',
              style: TextStyle(fontSize: 10, color: pz.textMuted),
            ),
          ),

          Divider(height: 0.5, color: pz.hairline),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(child: WindScaleLegend()),
                Text(
                  'Вода ${forecast.waterTempC}',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: pz.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VtmisStat extends StatelessWidget {
  final String label;
  final String primary;
  final Color? primaryColor;
  final String secondary;

  const _VtmisStat({
    required this.label,
    required this.primary,
    this.primaryColor,
    required this.secondary,
  });

  @override
  Widget build(BuildContext context) {
    final pz = context.pz;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 10, color: pz.textSecondary),
        ),
        const SizedBox(height: 1),
        Text(
          primary,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: primaryColor ?? pz.text,
          ),
        ),
        Text(
          secondary,
          style: TextStyle(fontSize: 10, color: pz.textMuted),
        ),
      ],
    );
  }
}

class _WindMapPainter extends CustomPainter {
  final bool isDark;
  final bool isInland;
  final Color arrowColor;
  final double flowDeg;

  const _WindMapPainter({
    required this.isDark,
    required this.isInland,
    required this.arrowColor,
    required this.flowDeg,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Subtle sea lat/lon grid
    final gridPaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withValues(alpha: 0.06)
      ..strokeWidth = 0.8;
    for (final yFrac in const [0.33, 0.66]) {
      canvas.drawLine(Offset(0, h * yFrac), Offset(w, h * yFrac), gridPaint);
    }
    for (final xFrac in const [0.33, 0.66]) {
      canvas.drawLine(Offset(w * xFrac, 0), Offset(w * xFrac, h), gridPaint);
    }

    // Coastline / inland basin shape
    final landFill = Paint()
      ..color = isDark
          ? const Color(0xEB262A30)
          : const Color(0xF2E2E0D6);
    final landStroke = Paint()
      ..color = (isDark ? Colors.white : const Color(0xFF3C3C43)).withValues(
        alpha: 0.18,
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final coastPath = Path();
    if (isInland) {
      coastPath.fillType = PathFillType.evenOdd;
      coastPath.addRect(Rect.fromLTWH(0, 0, w, h));
      coastPath.addOval(
        Rect.fromCenter(
          center: Offset(w * 0.50, h * 0.50),
          width: w * 0.62,
          height: h * 0.58,
        ),
      );
    } else {
      coastPath.moveTo(0, 0);
      coastPath.lineTo(w * 0.34, 0);
      coastPath.cubicTo(
        w * 0.28,
        h * 0.35,
        w * 0.42,
        h * 0.65,
        w * 0.30,
        h,
      );
      coastPath.lineTo(0, h);
      coastPath.close();
    }
    canvas.drawPath(coastPath, landFill);
    canvas.drawPath(coastPath, landStroke);

    // 3x5 wind vector grid
    final angle = WindMath.flowRotRad(flowDeg);
    final vectorPaint = Paint()
      ..color = arrowColor.withValues(alpha: 0.85)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    const xs = [0.14, 0.33, 0.52, 0.71, 0.89];
    const ys = [0.24, 0.52, 0.79];

    for (final yf in ys) {
      for (final xf in xs) {
        canvas.save();
        canvas.translate(w * xf, h * yf);
        canvas.rotate(angle);
        canvas.drawLine(const Offset(0, -8), const Offset(0, 7), vectorPaint);
        final head = Path()
          ..moveTo(-3.2, 3.5)
          ..lineTo(0, 7.8)
          ..lineTo(3.2, 3.5);
        canvas.drawPath(head, vectorPaint);
        canvas.restore();
      }
    }

    // Static spot pin (zero pulsing)
    final pinCenter = isInland
        ? Offset(w * 0.50, h * 0.50)
        : Offset(w * 0.38, h * 0.58);
    canvas.drawCircle(
      pinCenter,
      11,
      Paint()..color = arrowColor.withValues(alpha: 0.22),
    );
    canvas.drawCircle(pinCenter, 5, Paint()..color = arrowColor);
    canvas.drawCircle(
      pinCenter,
      5,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // unused math reference check guard removed
    math.pi;
  }

  @override
  bool shouldRepaint(covariant _WindMapPainter oldDelegate) {
    return oldDelegate.isDark != isDark ||
        oldDelegate.isInland != isInland ||
        oldDelegate.arrowColor != arrowColor ||
        oldDelegate.flowDeg != flowDeg;
  }
}
