import 'dart:math' as math;

/// Meteorological wind, compass, kite quiver fit, distance, and formatting helpers.
class WindMath {
  WindMath._();

  static const Map<String, double> compassDirs = {
    'N': 0,
    'NNE': 22.5,
    'NE': 45,
    'ENE': 67.5,
    'E': 90,
    'ESE': 112.5,
    'SE': 135,
    'SSE': 157.5,
    'S': 180,
    'SSW': 202.5,
    'SW': 225,
    'WSW': 247.5,
    'W': 270,
    'WNW': 292.5,
    'NW': 315,
    'NNW': 337.5,
  };

  /// Rotates a downward arrow glyph so it points downwind (meteorological flow convention).
  /// `flowDeg` represents the direction wind blows TOWARD (e.g. NE wind blows toward 225° SW).
  static double flowRotDeg(double flowDeg) => ((flowDeg + 180) % 360 + 360) % 360;

  static double flowRotRad(double flowDeg) => flowRotDeg(flowDeg) * math.pi / 180.0;

  static double angDiff(double a, double b) {
    final d = (a - b).abs() % 360;
    return d > 180 ? 360 - d : d;
  }

  static List<String> parseAllowedDirs(String windText) {
    return windText
        .split(RegExp(r'[\s,/]+'))
        .map((t) => t.trim().toUpperCase())
        .where((t) => compassDirs.containsKey(t))
        .toList();
  }

  /// Returns `true` / `false`, or `null` when a spot has no compass wind window (e.g. wake park).
  static bool? isDirAllowed(String windText, String dir) {
    final allowed = parseAllowedDirs(windText);
    final upper = dir.trim().toUpperCase();
    final targetDeg = compassDirs[upper];
    if (allowed.isEmpty || targetDeg == null) return null;
    return allowed.any((a) => angDiff(compassDirs[a]!, targetDeg) <= 22.5);
  }

  static ({double kts, String dir, double deg})? parseLiveWindText(String? liveWind) {
    if (liveWind == null || liveWind.isEmpty) return null;
    final match = RegExp(r'(\d+(?:\.\d+)?)\s*kts\s+([NSEW]{1,3})\b', caseSensitive: false)
        .firstMatch(liveWind);
    if (match == null) return null;
    final kts = double.tryParse(match.group(1)!);
    final dir = match.group(2)!.toUpperCase();
    final fromDeg = compassDirs[dir];
    if (kts == null || fromDeg == null) return null;
    return (kts: kts, dir: dir, deg: (fromDeg + 180) % 360);
  }

  static String recommendedKiteLabel(double kts) {
    if (kts < 13) return 'Foil 12m²';
    if (kts < 18) return '12m²';
    if (kts < 23) return '10m²';
    if (kts < 28) return '9m²';
    return '7–8m²';
  }

  static double haversineKm(double lat1, double lon1, double lat2, double lon2) {
    if (lat2 == 0 && lon2 == 0) return 0;
    const earthRadiusKm = 6371.0;
    double toRad(double x) => x * math.pi / 180.0;
    final rLat1 = toRad(lat1);
    final rLat2 = toRad(lat2);
    final dLat = rLat2 - rLat1;
    final dLon = toRad(lon2 - lon1);
    final h = math.pow(math.sin(dLat / 2), 2) +
        math.cos(rLat1) * math.cos(rLat2) * math.pow(math.sin(dLon / 2), 2);
    return earthRadiusKm * 2 * math.asin(math.sqrt(h.toDouble()));
  }

  static String formatDistanceLabel(double? km, String country) {
    if (km == null || km <= 0) return '';
    if (country != 'България' && country != 'Bulgaria') {
      return '${km.round()} км';
    }
    final mins = math.max(5, ((km * 1.25 / 65.0 * 60.0) / 5.0).round() * 5);
    final hours = mins ~/ 60;
    final rem = mins % 60;
    final timeStr = mins < 60
        ? '$mins мин'
        : rem > 0
            ? '$hours ч $rem мин'
            : '$hours ч';
    return '${km.round()} км · ~$timeStr';
  }

  static String formatAgeMinutes(int ageMin) {
    if (ageMin < 1) return 'сега';
    if (ageMin < 60) return 'преди $ageMin мин';
    return 'преди ${(ageMin / 60).round()} ч';
  }

  static String formatEur(num amount) {
    final s = amount.round().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final posFromEnd = s.length - i;
      if (i > 0 && posFromEnd % 3 == 0) {
        buf.write(' ');
      }
      buf.write(s[i]);
    }
    return buf.toString();
  }
}

/// Result of scoring a spot's current wind against the rider's kite quiver.
class KiteFitResult {
  final double kts;
  final String dir;
  final double deg;
  final bool live;
  final int idealKite;
  final int pickKite;
  final int score;
  final bool isOffshore;
  final bool kitable;
  final String label;

  const KiteFitResult({
    required this.kts,
    required this.dir,
    required this.deg,
    required this.live,
    required this.idealKite,
    required this.pickKite,
    required this.score,
    required this.isOffshore,
    required this.kitable,
    required this.label,
  });
}

KiteFitResult computeKiteFit({
  required double kts,
  required String dir,
  required double deg,
  required bool live,
  required String bestWindDirections,
  required List<String> sports,
  required List<int> quiver,
}) {
  final allowed = WindMath.isDirAllowed(bestWindDirections, dir);
  final offshore = allowed == false;
  final kitable = sports.contains('Кайт');
  final ideal = kts < 14
      ? 14
      : kts < 17
          ? 12
          : kts < 21
              ? 10
              : kts < 26
                  ? 9
                  : 7;

  final effectiveQuiver = quiver.isNotEmpty ? quiver : const [9, 12];
  var pick = effectiveQuiver.first;
  for (final k in effectiveQuiver) {
    if ((k - ideal).abs() < (pick - ideal).abs()) {
      pick = k;
    }
  }

  var score = (100 - (kts - 22).abs() * 7 - (pick - ideal).abs() * 8)
      .round()
      .clamp(0, 100);
  if (kts < 12 || offshore || !kitable) {
    score = 0;
  }

  final label = score >= 75
      ? 'Отлично'
      : score >= 50
          ? 'Добре'
          : score > 0
              ? 'Слабо'
              : 'Не става';

  return KiteFitResult(
    kts: kts,
    dir: dir,
    deg: deg,
    live: live,
    idealKite: ideal,
    pickKite: pick,
    score: score,
    isOffshore: offshore,
    kitable: kitable,
    label: label,
  );
}
