using KiteSocial.API.DTOs.Wind;
using KiteSocial.API.Services.Interfaces;
using Microsoft.AspNetCore.Mvc;

namespace KiteSocial.API.Controllers;

[ApiController]
[Route("api/[controller]")]
public class WindController : ControllerBase
{
    private readonly IWindService _windService;

    public WindController(IWindService windService)
    {
        _windService = windService;
    }

    [HttpGet("vtmis")]
    public async Task<ActionResult<IReadOnlyList<VtmisStationDto>>> GetVtmisStations(CancellationToken ct)
    {
        var stations = await _windService.GetVtmisStationsAsync(ct);
        return Ok(stations);
    }

    [HttpGet("vtmis/{stationId}")]
    public async Task<ActionResult<VtmisStationDto>> GetVtmisStation(string stationId, CancellationToken ct)
    {
        var station = await _windService.GetVtmisStationAsync(stationId, ct);
        if (station is null)
        {
            return NotFound(new { Message = "VTMIS station not found." });
        }

        return Ok(station);
    }

    [HttpPost("vtmis/refresh")]
    public async Task<ActionResult<IReadOnlyList<VtmisStationDto>>> RefreshVtmisStations(CancellationToken ct)
    {
        var refreshed = await _windService.RefreshVtmisStationsAsync(ct);
        return Ok(refreshed);
    }

    [HttpGet("spots/{spotId:guid}/forecast")]
    public async Task<ActionResult<SpotForecastDto>> GetSpotForecast(Guid spotId, CancellationToken ct)
    {
        var forecast = await _windService.GetSpotForecastAsync(spotId, ct);
        if (forecast is null)
        {
            return NotFound(new { Message = "Spot not found." });
        }

        return Ok(forecast);
    }
}
