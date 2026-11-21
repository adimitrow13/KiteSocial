using KiteSocial.API.Data;
using KiteSocial.API.DTOs.Auth;
using KiteSocial.API.DTOs.Users;
using KiteSocial.API.Models.Entities;
using KiteSocial.API.Services.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace KiteSocial.API.Services;

public class UserService : IUserService
{
    private readonly KiteSocialDbContext _context;

    public UserService(KiteSocialDbContext context)
    {
        _context = context;
    }

    public async Task<PublicUserProfileDto?> GetPublicProfileAsync(Guid userId, Guid? currentUserId)
    {
        var user = await _context.Users
            .Include(u => u.HomeSpot)
            .AsNoTracking()
            .FirstOrDefaultAsync(u => u.Id == userId);

        if (user == null)
        {
            return null;
        }

        var followersCount = await _context.UserFollows.CountAsync(f => f.FolloweeId == userId);
        var followingCount = await _context.UserFollows.CountAsync(f => f.FollowerId == userId);
        var sessionsCount = await _context.KiteSessions.CountAsync(s => s.UserId == userId);

        var jumpHeights = await _context.KiteSessions
            .Where(s => s.UserId == userId && s.MaxJumpHeightMeters != null)
            .Select(s => s.MaxJumpHeightMeters!.Value)
            .ToListAsync();
        double? maxJumpHeightRecord = jumpHeights.Count > 0 ? jumpHeights.Max() : null;

        var isFollowedByCurrentUser = currentUserId.HasValue
            && currentUserId.Value != userId
            && await _context.UserFollows.AnyAsync(f => f.FollowerId == currentUserId.Value && f.FolloweeId == userId);

        return new PublicUserProfileDto
        {
            Id = user.Id,
            Username = user.UserName ?? string.Empty,
            FullName = user.FullName,
            Bio = user.Bio,
            AvatarUrl = user.AvatarUrl,
            SkillLevel = user.SkillLevel,
            HomeSpotId = user.HomeSpotId,
            HomeSpotName = user.HomeSpot?.Name,
            FollowersCount = followersCount,
            FollowingCount = followingCount,
            SessionsCount = sessionsCount,
            MaxJumpHeightRecord = maxJumpHeightRecord,
            IsFollowedByCurrentUser = isFollowedByCurrentUser,
            CreatedAtUtc = user.CreatedAtUtc
        };
    }

    public async Task<(UserDto? User, string? ErrorMessage)> UpdateProfileAsync(Guid userId, UpdateProfileDto dto)
    {
        var user = await _context.Users
            .Include(u => u.HomeSpot)
            .FirstOrDefaultAsync(u => u.Id == userId);

        if (user == null)
        {
            return (null, "User not found.");
        }

        string? homeSpotName = null;
        if (dto.HomeSpotId.HasValue)
        {
            var spot = await _context.Spots
                .AsNoTracking()
                .FirstOrDefaultAsync(s => s.Id == dto.HomeSpotId.Value);
            if (spot == null)
            {
                return (null, "Referenced home spot does not exist.");
            }
            homeSpotName = spot.Name;
        }

        if (dto.SkillLevel.HasValue && !Enum.IsDefined(dto.SkillLevel.Value))
        {
            return (null, "Invalid skill level.");
        }

        if (!string.IsNullOrWhiteSpace(dto.FullName))
        {
            user.FullName = dto.FullName.Trim();
        }

        user.Bio = dto.Bio?.Trim();
        if (dto.SkillLevel.HasValue)
        {
            user.SkillLevel = dto.SkillLevel.Value;
        }
        user.HomeSpotId = dto.HomeSpotId;
        user.AvatarUrl = dto.AvatarUrl?.Trim();

        await _context.SaveChangesAsync();

        return (new UserDto
        {
            Id = user.Id,
            Username = user.UserName ?? string.Empty,
            Email = user.Email ?? string.Empty,
            FullName = user.FullName,
            Bio = user.Bio,
            AvatarUrl = user.AvatarUrl,
            SkillLevel = user.SkillLevel,
            HomeSpotId = user.HomeSpotId,
            HomeSpotName = homeSpotName,
            CreatedAtUtc = user.CreatedAtUtc
        }, null);
    }

    public async Task<FollowOperationResult> FollowUserAsync(Guid followerId, Guid followeeId)
    {
        if (followerId == followeeId)
        {
            return new FollowOperationResult(
                FollowOperationStatus.SelfFollowNotAllowed,
                ErrorMessage: "You cannot follow yourself.");
        }

        var targetExists = await _context.Users.AnyAsync(u => u.Id == followeeId);
        if (!targetExists)
        {
            return new FollowOperationResult(
                FollowOperationStatus.NotFound,
                ErrorMessage: "User not found.");
        }

        var alreadyFollowing = await _context.UserFollows
            .AnyAsync(f => f.FollowerId == followerId && f.FolloweeId == followeeId);

        if (!alreadyFollowing)
        {
            _context.UserFollows.Add(new UserFollow
            {
                FollowerId = followerId,
                FolloweeId = followeeId,
                CreatedAtUtc = DateTime.UtcNow
            });

            var follower = await _context.Users
                .AsNoTracking()
                .FirstOrDefaultAsync(u => u.Id == followerId);
            var followerName = follower?.UserName ?? "Someone";

            _context.Notifications.Add(new Notification
            {
                UserId = followeeId,
                ActorUserId = follower != null ? followerId : null,
                Type = "Follow",
                Title = "New Follower",
                Body = $"{followerName} started following you.",
                TargetId = followerId.ToString(),
                IsRead = false,
                CreatedAtUtc = DateTime.UtcNow
            });

            await _context.SaveChangesAsync();
        }

        var followersCount = await _context.UserFollows.CountAsync(f => f.FolloweeId == followeeId);
        return new FollowOperationResult(
            FollowOperationStatus.Success,
            new FollowResponseDto
            {
                IsFollowing = true,
                FollowersCount = followersCount
            });
    }

    public async Task<FollowOperationResult> UnfollowUserAsync(Guid followerId, Guid followeeId)
    {
        if (followerId == followeeId)
        {
            return new FollowOperationResult(
                FollowOperationStatus.SelfFollowNotAllowed,
                ErrorMessage: "You cannot unfollow yourself.");
        }

        var targetExists = await _context.Users.AnyAsync(u => u.Id == followeeId);
        if (!targetExists)
        {
            return new FollowOperationResult(
                FollowOperationStatus.NotFound,
                ErrorMessage: "User not found.");
        }

        var existingFollow = await _context.UserFollows
            .FirstOrDefaultAsync(f => f.FollowerId == followerId && f.FolloweeId == followeeId);

        if (existingFollow != null)
        {
            _context.UserFollows.Remove(existingFollow);
            await _context.SaveChangesAsync();
        }

        var followersCount = await _context.UserFollows.CountAsync(f => f.FolloweeId == followeeId);
        return new FollowOperationResult(
            FollowOperationStatus.Success,
            new FollowResponseDto
            {
                IsFollowing = false,
                FollowersCount = followersCount
            });
    }

    public async Task<IEnumerable<UserSummaryDto>?> GetFollowersAsync(Guid userId, Guid? currentUserId)
    {
        var userExists = await _context.Users.AnyAsync(u => u.Id == userId);
        if (!userExists)
        {
            return null;
        }

        var followers = await _context.UserFollows
            .Include(f => f.Follower)
            .ThenInclude(u => u.HomeSpot)
            .AsNoTracking()
            .Where(f => f.FolloweeId == userId)
            .OrderByDescending(f => f.CreatedAtUtc)
            .Select(f => f.Follower)
            .ToListAsync();

        return await MapUserSummariesAsync(followers, currentUserId);
    }

    public async Task<IEnumerable<UserSummaryDto>?> GetFollowingAsync(Guid userId, Guid? currentUserId)
    {
        var userExists = await _context.Users.AnyAsync(u => u.Id == userId);
        if (!userExists)
        {
            return null;
        }

        var following = await _context.UserFollows
            .Include(f => f.Followee)
            .ThenInclude(u => u.HomeSpot)
            .AsNoTracking()
            .Where(f => f.FollowerId == userId)
            .OrderByDescending(f => f.CreatedAtUtc)
            .Select(f => f.Followee)
            .ToListAsync();

        return await MapUserSummariesAsync(following, currentUserId);
    }

    public async Task<IEnumerable<UserSummaryDto>> SearchUsersAsync(string? query, Guid? currentUserId)
    {
        if (string.IsNullOrWhiteSpace(query))
        {
            return Array.Empty<UserSummaryDto>();
        }

        var termLower = query.Trim().ToLower();

        var users = await _context.Users
            .Include(u => u.HomeSpot)
            .AsNoTracking()
            .Where(u => (u.UserName != null && u.UserName.ToLower().Contains(termLower))
                     || u.FullName.ToLower().Contains(termLower))
            .OrderBy(u => u.FullName)
            .ThenBy(u => u.UserName)
            .Take(20)
            .ToListAsync();

        return await MapUserSummariesAsync(users, currentUserId);
    }

    private async Task<List<UserSummaryDto>> MapUserSummariesAsync(List<ApplicationUser> users, Guid? currentUserId)
    {
        var followedIds = new HashSet<Guid>();
        if (currentUserId.HasValue && users.Count > 0)
        {
            var userIds = users.Select(u => u.Id).ToList();
            var matchedFolloweeIds = await _context.UserFollows
                .Where(f => f.FollowerId == currentUserId.Value && userIds.Contains(f.FolloweeId))
                .Select(f => f.FolloweeId)
                .ToListAsync();
            followedIds = matchedFolloweeIds.ToHashSet();
        }

        return users.Select(u => new UserSummaryDto
        {
            Id = u.Id,
            Username = u.UserName ?? string.Empty,
            FullName = u.FullName,
            AvatarUrl = u.AvatarUrl,
            SkillLevel = u.SkillLevel,
            HomeSpotName = u.HomeSpot?.Name,
            IsFollowedByCurrentUser = followedIds.Contains(u.Id)
        }).ToList();
    }
}
