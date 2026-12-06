using KiteSocial.API.Data;
using KiteSocial.API.DTOs.Sessions;
using KiteSocial.API.DTOs.Spots;
using KiteSocial.API.Models.Entities;
using KiteSocial.API.Services.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace KiteSocial.API.Services;

public class SpotService : ISpotService
{
    private readonly KiteSocialDbContext _context;

    public SpotService(KiteSocialDbContext context)
    {
        _context = context;
    }

    public Task<IEnumerable<SpotDto>> GetAllSpotsAsync(string? search, string? country, WaterType? waterType) =>
        GetAllSpotsAsync(search, country, waterType, null);

    public async Task<IEnumerable<SpotDto>> GetAllSpotsAsync(
        string? search,
        string? country,
        WaterType? waterType,
        string? sport)
    {
        var query = _context.Spots
            .Include(s => s.CreatedBy)
            .Include(s => s.Sessions)
            .AsNoTracking()
            .AsQueryable();

        if (!string.IsNullOrWhiteSpace(search))
        {
            var searchLower = search.Trim().ToLower();
            query = query.Where(s => s.Name.ToLower().Contains(searchLower)
                                  || (s.ShortName != null && s.ShortName.ToLower().Contains(searchLower))
                                  || s.Country.ToLower().Contains(searchLower)
                                  || (s.Region != null && s.Region.ToLower().Contains(searchLower)));
        }

        if (!string.IsNullOrWhiteSpace(country) && !country.Trim().Equals("Всички", StringComparison.OrdinalIgnoreCase))
        {
            query = query.Where(s => s.Country.ToLower() == country.Trim().ToLower());
        }

        if (waterType.HasValue)
        {
            query = query.Where(s => s.WaterType == waterType.Value);
        }

        var spots = await query
            .OrderBy(s => s.Name)
            .ToListAsync();

        if (!string.IsNullOrWhiteSpace(sport) && !sport.Trim().Equals("Всички", StringComparison.OrdinalIgnoreCase))
        {
            var targetSport = sport.Trim();
            spots = spots
                .Where(s => ParseSports(s.SportsCsv)
                    .Any(sp => sp.Equals(targetSport, StringComparison.OrdinalIgnoreCase)))
                .ToList();
        }

        return spots.Select(MapSpotDto).ToList();
    }

    public async Task<SpotDto?> GetSpotByIdAsync(Guid id)
    {
        var spot = await _context.Spots
            .Include(s => s.CreatedBy)
            .Include(s => s.Sessions)
            .AsNoTracking()
            .FirstOrDefaultAsync(s => s.Id == id);

        if (spot == null) return null;

        return MapSpotDto(spot);
    }

    public async Task<SpotDto> CreateSpotAsync(CreateSpotDto dto, Guid? userId)
    {
        var sports = dto.Sports is { Count: > 0 }
            ? dto.Sports.Select(s => s.Trim()).Where(s => s.Length > 0).Distinct().ToList()
            : ["Кайт"];

        var spot = new Spot
        {
            Name = dto.Name,
            ShortName = string.IsNullOrWhiteSpace(dto.ShortName) ? null : dto.ShortName.Trim(),
            Country = dto.Country,
            Region = dto.Region,
            Latitude = dto.Latitude,
            Longitude = dto.Longitude,
            WaterType = dto.WaterType,
            BestWindDirections = dto.BestWindDirections,
            SportsCsv = string.Join(", ", sports),
            VtmisStationId = string.IsNullOrWhiteSpace(dto.VtmisStationId) ? null : dto.VtmisStationId.Trim(),
            Description = dto.Description,
            ImageUrl = dto.ImageUrl,
            CreatedById = userId,
            CreatedAtUtc = DateTime.UtcNow
        };

        _context.Spots.Add(spot);
        await _context.SaveChangesAsync();

        return MapSpotDto(spot);
    }

    private static SpotDto MapSpotDto(Spot spot) => new()
    {
        Id = spot.Id,
        Name = spot.Name,
        ShortName = spot.ShortName ?? spot.Name,
        Country = spot.Country,
        Region = spot.Region,
        Latitude = spot.Latitude,
        Longitude = spot.Longitude,
        WaterType = spot.WaterType,
        BestWindDirections = spot.BestWindDirections,
        Sports = ParseSports(spot.SportsCsv),
        VtmisStationId = spot.VtmisStationId,
        Description = spot.Description,
        ImageUrl = spot.ImageUrl,
        CreatedById = spot.CreatedById,
        CreatedByName = spot.CreatedBy?.FullName,
        SessionsCount = spot.Sessions.Count,
        CreatedAtUtc = spot.CreatedAtUtc
    };

    private static List<string> ParseSports(string? sportsCsv)
    {
        if (string.IsNullOrWhiteSpace(sportsCsv))
        {
            return ["Кайт"];
        }

        return sportsCsv
            .Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
            .ToList();
    }

    public async Task<IEnumerable<KiteSessionDto>?> GetSpotSessionsAsync(Guid spotId)
    {
        var spotExists = await _context.Spots.AnyAsync(s => s.Id == spotId);
        if (!spotExists) return null;

        return await _context.KiteSessions
            .Include(s => s.User)
            .Include(s => s.Spot)
            .Where(s => s.SpotId == spotId)
            .OrderByDescending(s => s.SessionDate)
            .Select(s => new KiteSessionDto
            {
                Id = s.Id,
                UserId = s.UserId,
                UserName = s.User.UserName ?? string.Empty,
                UserAvatarUrl = s.User.AvatarUrl,
                SpotId = s.SpotId,
                SpotName = s.Spot.Name,
                SpotCountry = s.Spot.Country,
                SessionDate = s.SessionDate,
                DurationMinutes = s.DurationMinutes,
                WindSpeedKnots = s.WindSpeedKnots,
                KiteSize = s.KiteSize,
                BoardType = s.BoardType,
                MaxJumpHeightMeters = s.MaxJumpHeightMeters,
                Notes = s.Notes,
                CreatedAtUtc = s.CreatedAtUtc
            })
            .ToListAsync();
    }
}
