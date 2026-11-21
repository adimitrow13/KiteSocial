using KiteSocial.API.DTOs.Auth;
using KiteSocial.API.DTOs.Users;

namespace KiteSocial.API.Services.Interfaces;

public enum FollowOperationStatus
{
    Success,
    NotFound,
    SelfFollowNotAllowed
}

public record FollowOperationResult(
    FollowOperationStatus Status,
    FollowResponseDto? Data = null,
    string? ErrorMessage = null);

public interface IUserService
{
    Task<PublicUserProfileDto?> GetPublicProfileAsync(Guid userId, Guid? currentUserId);
    Task<(UserDto? User, string? ErrorMessage)> UpdateProfileAsync(Guid userId, UpdateProfileDto dto);
    Task<FollowOperationResult> FollowUserAsync(Guid followerId, Guid followeeId);
    Task<FollowOperationResult> UnfollowUserAsync(Guid followerId, Guid followeeId);
    Task<IEnumerable<UserSummaryDto>?> GetFollowersAsync(Guid userId, Guid? currentUserId);
    Task<IEnumerable<UserSummaryDto>?> GetFollowingAsync(Guid userId, Guid? currentUserId);
    Task<IEnumerable<UserSummaryDto>> SearchUsersAsync(string? query, Guid? currentUserId);
}
