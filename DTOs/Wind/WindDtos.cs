namespace KiteSocial.API.DTOs.Wind;

/// <summary>
/// Real-time 1-minute meteorological telemetry from a Bulgarian Black Sea VTMIS station.
/// </summary>
public sealed class VtmisStationDto
{
    public string Id { get; set; } = string.Empty;
    public string Station { get; set; } = string.Empty;
    public double Kts { get; set; }
    public double Ms { get; set; }
    public double GustKts { get; set; }
    public string Direction { get; set; } = "NE";
    public int FlowDeg { get; set; }
    public int HeadingDeg { get; set; }
    public double TemperatureC { get; set; }
    public int PressureHpa { get; set; }
    public string UpdatedAt { get; set; } = string.Empty;
    public DateTime UpdatedAtUtc { get; set; } = DateTime.UtcNow;
    public string Source { get; set; } = "VTMIS";
}

/// <summary>
/// Single 2-hour wind and wave forecast slot.
/// </summary>
public sealed class HourlyWindSlotDto
{
    public string HourLabel { get; set; } = string.Empty;
    public int Kts { get; set; }
    public int GustKts { get; set; }
    public string Direction { get; set; } = "NE";
    public int FlowDeg { get; set; }
    public string WaveMeters { get; set; } = "0.5";
    public int TemperatureC { get; set; }
}

/// <summary>
/// Forecast day containing 6 daytime slots (09ч - 19ч).
/// </summary>
public sealed class DailyForecastDto
{
    public string Label { get; set; } = string.Empty;
    public List<HourlyWindSlotDto> Slots { get; set; } = [];
}

/// <summary>
/// Complete spot forecast combining optional live VTMIS station readings and multi-day hourly slots.
/// </summary>
public sealed class SpotForecastDto
{
    public Guid SpotId { get; set; }
    public string WaterTempC { get; set; } = "20°";
    public VtmisStationDto? LiveStation { get; set; }
    public List<DailyForecastDto> Days { get; set; } = [];
    public string Source { get; set; } = "Open-Meteo ICON-EU";
    public DateTime GeneratedAtUtc { get; set; } = DateTime.UtcNow;
}
