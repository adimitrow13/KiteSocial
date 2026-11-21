using KiteSocial.API.DTOs.Clubs;
using KiteSocial.API.Models.Entities;

namespace KiteSocial.API.Services.Interfaces;

public enum CreateClubResult
{
    Success,
    SpotNotFound,
    ClubAlreadyExists
}

public enum ClubActionResult
{
    Success,
    NotFound,
    Forbidden
}

public interface IClubService
{
    Task<SpotClubDto?> GetClubBySpotAsync(Guid spotId, Guid? currentUserId);
    Task<IEnumerable<SpotClubDto>> GetMyClubsAsync(Guid userId);
    Task<(CreateClubResult Result, SpotClubDto? Club, string? ErrorMessage)> CreateClubAsync(CreateSpotClubDto dto, Guid userId);
    Task<ClubJoinResponseDto?> JoinClubAsync(Guid clubId, Guid userId);
    Task<(ClubActionResult Result, IEnumerable<ClubMemberRequestDto>? Requests)> GetPendingRequestsAsync(Guid clubId, Guid currentUserId);
    Task<(ClubActionResult Result, ClubMemberRequestDto? Request)> ReviewJoinRequestAsync(Guid clubId, Guid targetUserId, bool approve, Guid currentUserId);
    Task<(ClubActionResult Result, SpotClubDto? Club)> UpdateAccessModeAsync(Guid clubId, ClubAccessMode accessMode, Guid currentUserId);
    Task<IEnumerable<ClubAnnouncementDto>?> GetAnnouncementsAsync(Guid clubId);
    Task<(ClubActionResult Result, ClubAnnouncementDto? Announcement)> CreateAnnouncementAsync(Guid clubId, CreateClubAnnouncementDto dto, Guid currentUserId);
}
