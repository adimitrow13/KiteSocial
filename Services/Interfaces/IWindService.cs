using KiteSocial.API.DTOs.Wind;

namespace KiteSocial.API.Services.Interfaces;

/// <summary>
/// Provides live VTMIS station telemetry and multi-day wind forecasts for spots.
/// </summary>
public interface IWindService
{
    Task<IReadOnlyList<VtmisStationDto>> GetVtmisStationsAsync(CancellationToken ct = default);
    Task<VtmisStationDto?> GetVtmisStationAsync(string stationId, CancellationToken ct = default);
    Task<IReadOnlyList<VtmisStationDto>> RefreshVtmisStationsAsync(CancellationToken ct = default);
    Task<SpotForecastDto?> GetSpotForecastAsync(Guid spotId, CancellationToken ct = default);
}
