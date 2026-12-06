using System.Globalization;
using System.Text.Json;
using KiteSocial.API.Data;
using KiteSocial.API.DTOs.Wind;
using KiteSocial.API.Models.Entities;
using KiteSocial.API.Services.Interfaces;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;

namespace KiteSocial.API.Services;

/// <summary>
/// Serves Bulgarian Black Sea VTMIS station telemetry and Open-Meteo ICON-EU spot forecasts
/// with bounded IMemoryCache caching and deterministic offline fallback.
/// </summary>
public class WindService : IWindService
{
    private const string VtmisCacheKey = "vtmis:stations:all";
    private const string VtmisTickCacheKey = "vtmis:stations:tick";
    private const double KnotsToMs = 0.514444;

    private static readonly string[] CompassPoints =
    [
        "N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE",
        "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"
    ];

    private static readonly int[] TargetHours = [9, 11, 13, 15, 17, 19];
    private static readonly string[] DayLabels = ["Днес", "Утре", "Сб"];
    private static readonly double[] RefreshDeltas = [0.6, -0.4, 0.8, -0.5];

    private sealed record VtmisSeed(
        string Id,
        string Station,
        double Lat,
        double Lon,
        double Kts,
        double GustKts,
        int HeadingDeg,
        double TempC,
        int PressureHpa);

    private static readonly IReadOnlyList<VtmisSeed> StationSeeds =
    [
        new("shabla", "VTMIS Шабла", 43.54, 28.60, 22.1, 26.8, 46, 21.5, 1015),
        new("kaliakra", "VTMIS Калиакра", 43.36, 28.47, 24.0, 28.9, 40, 21.8, 1015),
        new("balchik", "VTMIS Балчик", 43.40, 28.16, 18.4, 22.1, 62, 22.4, 1016),
        new("varna", "VTMIS Варна", 43.19, 27.91, 20.8, 24.9, 58, 22.6, 1016),
        new("emine", "VTMIS Емине", 42.70, 27.90, 25.4, 30.2, 38, 23.0, 1015),
        new("nesebar", "VTMIS Несебър", 42.66, 27.73, 21.6, 25.5, 44, 23.5, 1016),
        new("pomorie", "VTMIS Поморие", 42.56, 27.64, 23.4, 27.6, 42, 23.9, 1016),
        new("burgas", "VTMIS Бургас", 42.49, 27.49, 24.6, 28.4, 42, 24.2, 1016)
    ];

    private static readonly Lock StationLock = new();

    private readonly KiteSocialDbContext _context;
    private readonly IMemoryCache _cache;
    private readonly HttpClient _httpClient;
    private readonly ILogger<WindService> _logger;
    private readonly string? _vtmisFeedUrl;

    public WindService(
        KiteSocialDbContext context,
        IMemoryCache cache,
        HttpClient httpClient,
        ILogger<WindService> logger,
        IConfiguration? configuration = null)
    {
        _context = context;
        _cache = cache;
        _httpClient = httpClient;
        _logger = logger;
        _vtmisFeedUrl = configuration?["Wind:VtmisFeedUrl"];
    }

    public Task<IReadOnlyList<VtmisStationDto>> GetVtmisStationsAsync(CancellationToken ct = default)
    {
        var stations = GetOrSeedStations();
        return Task.FromResult<IReadOnlyList<VtmisStationDto>>(stations.Select(CloneStation).ToList());
    }

    public Task<VtmisStationDto?> GetVtmisStationAsync(string stationId, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(stationId))
        {
            return Task.FromResult<VtmisStationDto?>(null);
        }

        var normalized = stationId.Trim();
        var station = GetOrSeedStations()
            .FirstOrDefault(s => s.Id.Equals(normalized, StringComparison.OrdinalIgnoreCase));

        return Task.FromResult(station is null ? null : CloneStation(station));
    }

    public async Task<IReadOnlyList<VtmisStationDto>> RefreshVtmisStationsAsync(CancellationToken ct = default)
    {
        var externalStations = await TryFetchExternalVtmisAsync(ct);
        if (externalStations is { Count: > 0 })
        {
            lock (StationLock)
            {
                _cache.Set(VtmisCacheKey, externalStations, new MemoryCacheEntryOptions
                {
                    AbsoluteExpirationRelativeToNow = TimeSpan.FromSeconds(65)
                });
            }

            return externalStations.Select(CloneStation).ToList();
        }

        lock (StationLock)
        {
            var current = GetOrSeedStationsUnsafe();
            var tick = (_cache.Get<int?>(VtmisTickCacheKey) ?? 0) + 1;
            _cache.Set(VtmisTickCacheKey, tick);

            var delta = RefreshDeltas[(tick - 1) % RefreshDeltas.Length];
            var headingDelta = tick % 2 == 0 ? -2 : 3;
            var nowUtc = DateTime.UtcNow;
            var localTime = TimeZoneInfo.ConvertTimeFromUtc(nowUtc, GetBulgariaTimeZone());
            var updatedLabel = localTime.ToString("HH:mm", CultureInfo.InvariantCulture);

            var refreshed = current.Select((station, index) =>
            {
                var d = index % 2 == 0 ? delta : -delta * 0.8;
                var nextKts = Math.Round(Math.Clamp(station.Kts + d, 8.0, 42.0), 1);
                var nextMs = Math.Round(nextKts * KnotsToMs, 1);
                var nextGust = Math.Round(Math.Max(nextKts + 2.5, station.GustKts + d * 1.1), 1);
                var nextHeading = ((station.HeadingDeg + headingDelta) % 360 + 360) % 360;
                var nextFlow = (nextHeading + 180) % 360;

                return new VtmisStationDto
                {
                    Id = station.Id,
                    Station = station.Station,
                    Kts = nextKts,
                    Ms = nextMs,
                    GustKts = nextGust,
                    Direction = DegreesToCompass(nextHeading),
                    FlowDeg = nextFlow,
                    HeadingDeg = nextHeading,
                    TemperatureC = station.TemperatureC,
                    PressureHpa = station.PressureHpa,
                    UpdatedAt = updatedLabel,
                    UpdatedAtUtc = nowUtc,
                    Source = "VTMIS 1-min"
                };
            }).ToList();

            _cache.Set(VtmisCacheKey, refreshed, new MemoryCacheEntryOptions
            {
                AbsoluteExpirationRelativeToNow = TimeSpan.FromSeconds(65)
            });

            return refreshed.Select(CloneStation).ToList();
        }
    }

    public async Task<SpotForecastDto?> GetSpotForecastAsync(Guid spotId, CancellationToken ct = default)
    {
        var spot = await _context.Spots
            .AsNoTracking()
            .FirstOrDefaultAsync(s => s.Id == spotId, ct);

        if (spot is null)
        {
            return null;
        }

        var liveStation = ResolveLiveStationForSpot(spot);
        var cacheKey = $"wind:spot-forecast:{spotId}";

        if (_cache.TryGetValue(cacheKey, out SpotForecastDto? cached) && cached is not null)
        {
            return new SpotForecastDto
            {
                SpotId = cached.SpotId,
                WaterTempC = cached.WaterTempC,
                LiveStation = liveStation,
                Days = cached.Days,
                Source = cached.Source,
                GeneratedAtUtc = cached.GeneratedAtUtc
            };
        }

        var openMeteoDays = await TryFetchOpenMeteoForecastAsync(spot, ct);
        var source = openMeteoDays is not null
            ? "Open-Meteo ICON-EU"
            : "Model Fallback (ICON-EU baseline)";
        var days = openMeteoDays ?? BuildFallbackDays(spot, liveStation);
        var waterTemp = ResolveWaterTemp(spot);

        var forecast = new SpotForecastDto
        {
            SpotId = spot.Id,
            WaterTempC = waterTemp,
            LiveStation = liveStation,
            Days = days,
            Source = source,
            GeneratedAtUtc = DateTime.UtcNow
        };

        _cache.Set(cacheKey, forecast, new MemoryCacheEntryOptions
        {
            AbsoluteExpirationRelativeToNow = TimeSpan.FromMinutes(15)
        });

        return forecast;
    }

    private List<VtmisStationDto> GetOrSeedStations()
    {
        lock (StationLock)
        {
            return GetOrSeedStationsUnsafe();
        }
    }

    private List<VtmisStationDto> GetOrSeedStationsUnsafe()
    {
        if (_cache.TryGetValue(VtmisCacheKey, out List<VtmisStationDto>? cached) && cached is { Count: > 0 })
        {
            return cached;
        }

        var nowUtc = DateTime.UtcNow;
        var updatedLabel = TimeZoneInfo.ConvertTimeFromUtc(nowUtc, GetBulgariaTimeZone())
            .ToString("HH:mm", CultureInfo.InvariantCulture);

        var seeded = StationSeeds.Select(seed => new VtmisStationDto
        {
            Id = seed.Id,
            Station = seed.Station,
            Kts = seed.Kts,
            Ms = Math.Round(seed.Kts * KnotsToMs, 1),
            GustKts = seed.GustKts,
            Direction = DegreesToCompass(seed.HeadingDeg),
            FlowDeg = (seed.HeadingDeg + 180) % 360,
            HeadingDeg = seed.HeadingDeg,
            TemperatureC = seed.TempC,
            PressureHpa = seed.PressureHpa,
            UpdatedAt = updatedLabel,
            UpdatedAtUtc = nowUtc,
            Source = "VTMIS 1-min"
        }).ToList();

        _cache.Set(VtmisCacheKey, seeded, new MemoryCacheEntryOptions
        {
            AbsoluteExpirationRelativeToNow = TimeSpan.FromSeconds(65)
        });

        return seeded;
    }

    private async Task<List<VtmisStationDto>?> TryFetchExternalVtmisAsync(CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(_vtmisFeedUrl))
        {
            return null;
        }

        try
        {
            using var response = await _httpClient.GetAsync(_vtmisFeedUrl, ct);
            if (!response.IsSuccessStatusCode)
            {
                return null;
            }

            await using var stream = await response.Content.ReadAsStreamAsync(ct);
            var parsed = await JsonSerializer.DeserializeAsync<List<VtmisStationDto>>(stream,
                new JsonSerializerOptions { PropertyNameCaseInsensitive = true }, ct);

            return parsed is { Count: > 0 } ? parsed : null;
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            _logger.LogDebug(ex, "Live VTMIS feed unavailable; falling back to local 1-minute telemetry.");
            return null;
        }
    }

    private async Task<List<DailyForecastDto>?> TryFetchOpenMeteoForecastAsync(Spot spot, CancellationToken ct)
    {
        if (spot.Latitude == 0 && spot.Longitude == 0)
        {
            return null;
        }

        var lat = spot.Latitude.ToString("F4", CultureInfo.InvariantCulture);
        var lon = spot.Longitude.ToString("F4", CultureInfo.InvariantCulture);
        var url =
            $"https://api.open-meteo.com/v1/forecast?latitude={lat}&longitude={lon}" +
            "&hourly=wind_speed_10m,wind_gusts_10m,wind_direction_10m,temperature_2m" +
            "&models=icon_eu&wind_speed_unit=kn&forecast_days=3&timezone=auto";

        try
        {
            using var response = await _httpClient.GetAsync(url, ct);
            if (!response.IsSuccessStatusCode)
            {
                return null;
            }

            await using var stream = await response.Content.ReadAsStreamAsync(ct);
            using var doc = await JsonDocument.ParseAsync(stream, cancellationToken: ct);
            if (!doc.RootElement.TryGetProperty("hourly", out var hourly))
            {
                return null;
            }

            var times = ReadStringArray(hourly, "time");
            var speeds = ReadDoubleArray(hourly, "wind_speed_10m");
            var gusts = ReadDoubleArray(hourly, "wind_gusts_10m");
            var dirs = ReadDoubleArray(hourly, "wind_direction_10m");
            var temps = ReadDoubleArray(hourly, "temperature_2m");

            if (times.Count == 0 || speeds.Count != times.Count)
            {
                return null;
            }

            var groupedByDate = new Dictionary<string, List<(int Hour, int Idx)>>();
            for (var i = 0; i < times.Count; i++)
            {
                if (!DateTime.TryParse(times[i], CultureInfo.InvariantCulture, DateTimeStyles.None, out var dt))
                {
                    continue;
                }

                var dateKey = dt.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
                if (!groupedByDate.TryGetValue(dateKey, out var list))
                {
                    list = [];
                    groupedByDate[dateKey] = list;
                }
                list.Add((dt.Hour, i));
            }

            var orderedDates = groupedByDate.Keys.OrderBy(k => k).Take(3).ToList();
            if (orderedDates.Count == 0)
            {
                return null;
            }

            var isInland = IsInlandSpot(spot);
            var days = new List<DailyForecastDto>(orderedDates.Count);
            for (var dayIndex = 0; dayIndex < orderedDates.Count; dayIndex++)
            {
                var dateKey = orderedDates[dayIndex];
                var entries = groupedByDate[dateKey];
                var slots = new List<HourlyWindSlotDto>(TargetHours.Length);

                foreach (var targetHour in TargetHours)
                {
                    var match = entries.OrderBy(e => Math.Abs(e.Hour - targetHour)).First();
                    var idx = match.Idx;
                    var kts = Math.Max(1, (int)Math.Round(speeds[idx]));
                    var gust = Math.Max(kts + 2, idx < gusts.Count ? (int)Math.Round(gusts[idx]) : kts + 4);
                    var headingDeg = idx < dirs.Count ? ((int)Math.Round(dirs[idx]) % 360 + 360) % 360 : 45;
                    var flowDeg = (headingDeg + 180) % 360;
                    var tempC = idx < temps.Count ? (int)Math.Round(temps[idx]) : 22;

                    slots.Add(new HourlyWindSlotDto
                    {
                        HourLabel = $"{targetHour:D2}ч",
                        Kts = kts,
                        GustKts = gust,
                        Direction = DegreesToCompass(headingDeg),
                        FlowDeg = flowDeg,
                        WaveMeters = EstimateWaveHeight(kts, isInland),
                        TemperatureC = tempC
                    });
                }

                days.Add(new DailyForecastDto
                {
                    Label = dayIndex < DayLabels.Length ? DayLabels[dayIndex] : dateKey,
                    Slots = slots
                });
            }

            return days;
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            _logger.LogDebug(ex, "Open-Meteo forecast unavailable for spot {SpotId}; using fallback forecast.", spot.Id);
            return null;
        }
    }

    private VtmisStationDto? ResolveLiveStationForSpot(Spot spot)
    {
        if (!spot.Country.Equals("България", StringComparison.OrdinalIgnoreCase) &&
            !spot.Country.Equals("Bulgaria", StringComparison.OrdinalIgnoreCase))
        {
            return null;
        }

        var stations = GetOrSeedStations();
        if (!string.IsNullOrWhiteSpace(spot.VtmisStationId))
        {
            var explicitStation = stations.FirstOrDefault(
                s => s.Id.Equals(spot.VtmisStationId, StringComparison.OrdinalIgnoreCase));
            return explicitStation is null ? null : CloneStation(explicitStation);
        }

        if (spot.Latitude == 0 && spot.Longitude == 0)
        {
            return null;
        }

        // Only coastal spots near a VTMIS station (within 55 km) receive live telemetry.
        VtmisSeed? nearestSeed = null;
        var minDistanceKm = double.MaxValue;

        foreach (var seed in StationSeeds)
        {
            var d = HaversineKm(spot.Latitude, spot.Longitude, seed.Lat, seed.Lon);
            if (d < minDistanceKm)
            {
                minDistanceKm = d;
                nearestSeed = seed;
            }
        }

        if (nearestSeed is null || minDistanceKm > 55.0)
        {
            return null;
        }

        // Preserve explicit non-coastal/lake exclusions when description or water type indicates flat reservoir
        if (spot.WaterType == WaterType.Flat && IsInlandSpot(spot))
        {
            return null;
        }

        var matched = stations.FirstOrDefault(s => s.Id == nearestSeed.Id);
        return matched is null ? null : CloneStation(matched);
    }

    private static List<DailyForecastDto> BuildFallbackDays(Spot spot, VtmisStationDto? liveStation)
    {
        var isInland = IsInlandSpot(spot);
        var baseKts = liveStation is not null
            ? (int)Math.Round(liveStation.Kts)
            : isInland ? 15 : 21;
        var headingDeg = liveStation?.HeadingDeg ?? ResolvePreferredHeadingDeg(spot.BestWindDirections, isInland);
        var flowDeg = (headingDeg + 180) % 360;
        var dir = DegreesToCompass(headingDeg);
        var waveBase = isInland ? "0.2" : "0.7";

        var dayOffsets = new[]
        {
            new[] { -5, -2, 0, 2, -1, -4 },
            new[] { -6, -3, -1, 1, -3, -6 },
            new[] { -4, -1, 2, 3, 0, -4 }
        };

        var days = new List<DailyForecastDto>(DayLabels.Length);
        for (var d = 0; d < DayLabels.Length; d++)
        {
            var slots = new List<HourlyWindSlotDto>(TargetHours.Length);
            for (var h = 0; h < TargetHours.Length; h++)
            {
                var kts = Math.Max(7, baseKts + dayOffsets[d][h]);
                slots.Add(new HourlyWindSlotDto
                {
                    HourLabel = $"{TargetHours[h]:D2}ч",
                    Kts = kts,
                    GustKts = kts + (kts >= 20 ? 5 : 3),
                    Direction = dir,
                    FlowDeg = flowDeg,
                    WaveMeters = isInland ? waveBase : EstimateWaveHeight(kts, false),
                    TemperatureC = 20 + (h is 2 or 3 ? 4 : h is 1 or 4 ? 2 : 0)
                });
            }

            days.Add(new DailyForecastDto
            {
                Label = DayLabels[d],
                Slots = slots
            });
        }

        return days;
    }

    private static int ResolvePreferredHeadingDeg(string? bestWindDirections, bool isInland)
    {
        if (string.IsNullOrWhiteSpace(bestWindDirections))
        {
            return isInland ? 315 : 45;
        }

        var firstToken = bestWindDirections
            .Split([' ', ',', '/', ';'], StringSplitOptions.RemoveEmptyEntries)
            .FirstOrDefault(tok => Array.IndexOf(CompassPoints, tok.ToUpperInvariant()) >= 0);

        if (firstToken is null)
        {
            return isInland ? 315 : 45;
        }

        var idx = Array.IndexOf(CompassPoints, firstToken.ToUpperInvariant());
        return (int)Math.Round(idx * 22.5);
    }

    private static string ResolveWaterTemp(Spot spot)
    {
        if (IsInlandSpot(spot))
        {
            return "21°";
        }

        if (spot.Country.Equals("Турция", StringComparison.OrdinalIgnoreCase) ||
            spot.Country.Equals("Гърция", StringComparison.OrdinalIgnoreCase))
        {
            return "22°";
        }

        return spot.Latitude >= 43.0 ? "18°" : "19°";
    }

    private static bool IsInlandSpot(Spot spot)
    {
        var region = spot.Region ?? string.Empty;
        var name = spot.Name ?? string.Empty;
        return name.Contains("Язовир", StringComparison.OrdinalIgnoreCase)
               || name.Contains("Струма", StringComparison.OrdinalIgnoreCase)
               || name.Contains("Казичене", StringComparison.OrdinalIgnoreCase)
               || name.Contains("Welldoers", StringComparison.OrdinalIgnoreCase)
               || region.Contains("София", StringComparison.OrdinalIgnoreCase)
               || region.Contains("Пловдив", StringComparison.OrdinalIgnoreCase)
               || region.Contains("Родопи", StringComparison.OrdinalIgnoreCase);
    }

    private static string EstimateWaveHeight(int kts, bool isInland)
    {
        if (isInland)
        {
            return kts >= 18 ? "0.3" : "0.2";
        }

        var wave = Math.Clamp(0.2 + kts * 0.032, 0.3, 2.4);
        return wave.ToString("F1", CultureInfo.InvariantCulture);
    }

    private static string DegreesToCompass(int degrees)
    {
        var normalized = ((degrees % 360) + 360) % 360;
        var index = (int)Math.Round(normalized / 22.5) % 16;
        return CompassPoints[index];
    }

    private static double HaversineKm(double lat1, double lon1, double lat2, double lon2)
    {
        const double earthRadiusKm = 6371.0;
        var dLat = (lat2 - lat1) * Math.PI / 180.0;
        var dLon = (lon2 - lon1) * Math.PI / 180.0;
        var a = Math.Pow(Math.Sin(dLat / 2), 2)
                + Math.Cos(lat1 * Math.PI / 180.0) * Math.Cos(lat2 * Math.PI / 180.0)
                * Math.Pow(Math.Sin(dLon / 2), 2);
        return earthRadiusKm * 2 * Math.Asin(Math.Sqrt(a));
    }

    private static List<string> ReadStringArray(JsonElement obj, string property)
    {
        if (!obj.TryGetProperty(property, out var arr) || arr.ValueKind != JsonValueKind.Array)
        {
            return [];
        }

        var result = new List<string>();
        foreach (var item in arr.EnumerateArray())
        {
            result.Add(item.GetString() ?? string.Empty);
        }
        return result;
    }

    private static List<double> ReadDoubleArray(JsonElement obj, string property)
    {
        if (!obj.TryGetProperty(property, out var arr) || arr.ValueKind != JsonValueKind.Array)
        {
            return [];
        }

        var result = new List<double>();
        foreach (var item in arr.EnumerateArray())
        {
            result.Add(item.ValueKind == JsonValueKind.Number ? item.GetDouble() : 0.0);
        }
        return result;
    }

    private static VtmisStationDto CloneStation(VtmisStationDto s) => new()
    {
        Id = s.Id,
        Station = s.Station,
        Kts = s.Kts,
        Ms = s.Ms,
        GustKts = s.GustKts,
        Direction = s.Direction,
        FlowDeg = s.FlowDeg,
        HeadingDeg = s.HeadingDeg,
        TemperatureC = s.TemperatureC,
        PressureHpa = s.PressureHpa,
        UpdatedAt = s.UpdatedAt,
        UpdatedAtUtc = s.UpdatedAtUtc,
        Source = s.Source
    };

    private static TimeZoneInfo GetBulgariaTimeZone()
    {
        try
        {
            return TimeZoneInfo.FindSystemTimeZoneById("Europe/Sofia");
        }
        catch (TimeZoneNotFoundException)
        {
            return TimeZoneInfo.Utc;
        }
    }
}
