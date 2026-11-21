using System.Security.Cryptography;
using KiteSocial.API.Data;
using KiteSocial.API.DTOs.Clubs;
using KiteSocial.API.Models.Entities;
using KiteSocial.API.Services.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace KiteSocial.API.Services;

public class ClubService : IClubService
{
    private const string InviteCodeAlphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
    private readonly KiteSocialDbContext _context;

    public ClubService(KiteSocialDbContext context)
    {
        _context = context;
    }

    public async Task<SpotClubDto?> GetClubBySpotAsync(Guid spotId, Guid? currentUserId)
    {
        var club = await _context.SpotClubs
            .Include(c => c.Spot)
            .Include(c => c.CreatedBy)
            .Include(c => c.Memberships)
            .Include(c => c.Announcements)
            .AsNoTracking()
            .FirstOrDefaultAsync(c => c.SpotId == spotId);

        return club == null ? null : MapToSpotClubDto(club, currentUserId);
    }

    public async Task<IEnumerable<SpotClubDto>> GetMyClubsAsync(Guid userId)
    {
        var clubs = await _context.SpotClubs
            .Include(c => c.Spot)
            .Include(c => c.CreatedBy)
            .Include(c => c.Memberships)
            .Include(c => c.Announcements)
            .AsNoTracking()
            .Where(c => c.Memberships.Any(m =>
                m.UserId == userId &&
                (m.Status == ClubMembershipStatus.Approved || m.Status == ClubMembershipStatus.Pending)))
            .OrderByDescending(c => c.CreatedAtUtc)
            .ToListAsync();

        return clubs.Select(c => MapToSpotClubDto(c, userId)).ToList();
    }

    public async Task<(CreateClubResult Result, SpotClubDto? Club, string? ErrorMessage)> CreateClubAsync(
        CreateSpotClubDto dto,
        Guid userId)
    {
        var spot = await _context.Spots.AsNoTracking().FirstOrDefaultAsync(s => s.Id == dto.SpotId);
        if (spot == null)
        {
            return (CreateClubResult.SpotNotFound, null, "Spot not found.");
        }

        var existingClub = await _context.SpotClubs.AnyAsync(c => c.SpotId == dto.SpotId);
        if (existingClub)
        {
            return (CreateClubResult.ClubAlreadyExists, null, "This spot already has a registered official club.");
        }

        var inviteCode = await GenerateUniqueInviteCodeAsync();

        var club = new SpotClub
        {
            SpotId = dto.SpotId,
            Name = dto.Name.Trim(),
            Description = string.IsNullOrWhiteSpace(dto.Description) ? null : dto.Description.Trim(),
            ContactInfo = string.IsNullOrWhiteSpace(dto.ContactInfo) ? null : dto.ContactInfo.Trim(),
            InviteCode = inviteCode,
            Verified = true,
            AccessMode = dto.AccessMode,
            CreatedById = userId,
            CreatedAtUtc = DateTime.UtcNow
        };

        var adminMembership = new ClubMembership
        {
            ClubId = club.Id,
            UserId = userId,
            Role = ClubRole.Admin,
            Status = ClubMembershipStatus.Approved,
            CreatedAtUtc = DateTime.UtcNow
        };

        _context.SpotClubs.Add(club);
        _context.ClubMemberships.Add(adminMembership);
        await _context.SaveChangesAsync();

        var creator = await _context.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId);

        var clubDto = new SpotClubDto
        {
            Id = club.Id,
            SpotId = club.SpotId,
            SpotName = spot.Name,
            Name = club.Name,
            Description = club.Description,
            ContactInfo = club.ContactInfo,
            InviteCode = club.InviteCode,
            Verified = club.Verified,
            AccessMode = club.AccessMode,
            CreatedById = club.CreatedById,
            CreatedByName = FormatUserDisplayName(creator),
            MembersCount = 1,
            AnnouncementsCount = 0,
            PendingRequestsCount = 0,
            CurrentUserMembershipStatus = ClubMembershipStatus.Approved,
            CurrentUserRole = ClubRole.Admin,
            CreatedAtUtc = club.CreatedAtUtc
        };

        return (CreateClubResult.Success, clubDto, null);
    }

    public async Task<ClubJoinResponseDto?> JoinClubAsync(Guid clubId, Guid userId)
    {
        var club = await _context.SpotClubs.FirstOrDefaultAsync(c => c.Id == clubId);
        if (club == null) return null;

        var membership = await _context.ClubMemberships
            .FirstOrDefaultAsync(m => m.ClubId == clubId && m.UserId == userId);

        var targetStatus = club.AccessMode == ClubAccessMode.Open
            ? ClubMembershipStatus.Approved
            : ClubMembershipStatus.Pending;

        if (membership == null)
        {
            membership = new ClubMembership
            {
                ClubId = clubId,
                UserId = userId,
                Role = ClubRole.Member,
                Status = targetStatus,
                CreatedAtUtc = DateTime.UtcNow
            };
            _context.ClubMemberships.Add(membership);
            await _context.SaveChangesAsync();
        }
        else if (membership.Status == ClubMembershipStatus.Approved)
        {
            // Preserve existing active membership and role.
        }
        else if (membership.Status == ClubMembershipStatus.Pending)
        {
            if (club.AccessMode == ClubAccessMode.Open)
            {
                membership.Status = ClubMembershipStatus.Approved;
                membership.UpdatedAtUtc = DateTime.UtcNow;
                await _context.SaveChangesAsync();
            }
        }
        else
        {
            // Re-applying after a previous rejection.
            membership.Role = ClubRole.Member;
            membership.Status = targetStatus;
            membership.UpdatedAtUtc = DateTime.UtcNow;
            await _context.SaveChangesAsync();
        }

        var membersCount = await _context.ClubMemberships
            .CountAsync(m => m.ClubId == clubId && m.Status == ClubMembershipStatus.Approved);

        var effectiveRole = membership.Status == ClubMembershipStatus.Approved
            ? membership.Role
            : ClubRole.None;

        var message = membership.Status == ClubMembershipStatus.Approved
            ? "Successfully joined the club."
            : "Membership request sent and pending admin approval.";

        return new ClubJoinResponseDto
        {
            ClubId = clubId,
            Status = membership.Status,
            Role = effectiveRole,
            MembersCount = membersCount,
            Message = message
        };
    }

    public async Task<(ClubActionResult Result, IEnumerable<ClubMemberRequestDto>? Requests)> GetPendingRequestsAsync(
        Guid clubId,
        Guid currentUserId)
    {
        var club = await _context.SpotClubs.AsNoTracking().FirstOrDefaultAsync(c => c.Id == clubId);
        if (club == null) return (ClubActionResult.NotFound, null);

        if (!await IsClubAdminAsync(club, currentUserId))
        {
            return (ClubActionResult.Forbidden, null);
        }

        var requests = await _context.ClubMemberships
            .Include(m => m.User)
            .AsNoTracking()
            .Where(m => m.ClubId == clubId && m.Status == ClubMembershipStatus.Pending)
            .OrderBy(m => m.CreatedAtUtc)
            .Select(m => new ClubMemberRequestDto
            {
                Id = m.Id,
                ClubId = m.ClubId,
                UserId = m.UserId,
                Username = m.User != null ? (m.User.UserName ?? string.Empty) : string.Empty,
                FullName = m.User != null ? m.User.FullName : string.Empty,
                AvatarUrl = m.User != null ? m.User.AvatarUrl : null,
                SkillLevel = m.User != null ? m.User.SkillLevel : SkillLevel.Beginner,
                Status = m.Status,
                CreatedAtUtc = m.CreatedAtUtc
            })
            .ToListAsync();

        return (ClubActionResult.Success, requests);
    }

    public async Task<(ClubActionResult Result, ClubMemberRequestDto? Request)> ReviewJoinRequestAsync(
        Guid clubId,
        Guid targetUserId,
        bool approve,
        Guid currentUserId)
    {
        var club = await _context.SpotClubs.AsNoTracking().FirstOrDefaultAsync(c => c.Id == clubId);
        if (club == null) return (ClubActionResult.NotFound, null);

        if (!await IsClubAdminAsync(club, currentUserId))
        {
            return (ClubActionResult.Forbidden, null);
        }

        var membership = await _context.ClubMemberships
            .Include(m => m.User)
            .FirstOrDefaultAsync(m => m.ClubId == clubId && m.UserId == targetUserId);

        if (membership == null) return (ClubActionResult.NotFound, null);

        membership.Status = approve ? ClubMembershipStatus.Approved : ClubMembershipStatus.Rejected;
        membership.UpdatedAtUtc = DateTime.UtcNow;
        await _context.SaveChangesAsync();

        return (ClubActionResult.Success, new ClubMemberRequestDto
        {
            Id = membership.Id,
            ClubId = membership.ClubId,
            UserId = membership.UserId,
            Username = membership.User?.UserName ?? string.Empty,
            FullName = membership.User?.FullName ?? string.Empty,
            AvatarUrl = membership.User?.AvatarUrl,
            SkillLevel = membership.User?.SkillLevel ?? SkillLevel.Beginner,
            Status = membership.Status,
            CreatedAtUtc = membership.CreatedAtUtc
        });
    }

    public async Task<(ClubActionResult Result, SpotClubDto? Club)> UpdateAccessModeAsync(
        Guid clubId,
        ClubAccessMode accessMode,
        Guid currentUserId)
    {
        var club = await _context.SpotClubs
            .Include(c => c.Spot)
            .Include(c => c.CreatedBy)
            .Include(c => c.Memberships)
            .Include(c => c.Announcements)
            .FirstOrDefaultAsync(c => c.Id == clubId);

        if (club == null) return (ClubActionResult.NotFound, null);

        if (!IsClubAdminFromLoadedClub(club, currentUserId))
        {
            return (ClubActionResult.Forbidden, null);
        }

        club.AccessMode = accessMode;
        await _context.SaveChangesAsync();

        return (ClubActionResult.Success, MapToSpotClubDto(club, currentUserId));
    }

    public async Task<IEnumerable<ClubAnnouncementDto>?> GetAnnouncementsAsync(Guid clubId)
    {
        var clubExists = await _context.SpotClubs.AnyAsync(c => c.Id == clubId);
        if (!clubExists) return null;

        var announcements = await _context.ClubAnnouncements
            .Include(a => a.Author)
            .AsNoTracking()
            .Where(a => a.ClubId == clubId)
            .OrderByDescending(a => a.CreatedAtUtc)
            .ToListAsync();

        return announcements.Select(a => new ClubAnnouncementDto
        {
            Id = a.Id,
            ClubId = a.ClubId,
            AuthorId = a.AuthorId,
            AuthorName = FormatUserDisplayName(a.Author),
            AuthorAvatarUrl = a.Author?.AvatarUrl,
            Content = a.Content,
            CreatedAtUtc = a.CreatedAtUtc
        }).ToList();
    }

    public async Task<(ClubActionResult Result, ClubAnnouncementDto? Announcement)> CreateAnnouncementAsync(
        Guid clubId,
        CreateClubAnnouncementDto dto,
        Guid currentUserId)
    {
        var club = await _context.SpotClubs.AsNoTracking().FirstOrDefaultAsync(c => c.Id == clubId);
        if (club == null) return (ClubActionResult.NotFound, null);

        if (!await IsClubAdminAsync(club, currentUserId))
        {
            return (ClubActionResult.Forbidden, null);
        }

        var announcement = new ClubAnnouncement
        {
            ClubId = clubId,
            AuthorId = currentUserId,
            Content = dto.Content.Trim(),
            CreatedAtUtc = DateTime.UtcNow
        };

        _context.ClubAnnouncements.Add(announcement);
        await _context.SaveChangesAsync();

        var author = await _context.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == currentUserId);

        return (ClubActionResult.Success, new ClubAnnouncementDto
        {
            Id = announcement.Id,
            ClubId = announcement.ClubId,
            AuthorId = announcement.AuthorId,
            AuthorName = FormatUserDisplayName(author),
            AuthorAvatarUrl = author?.AvatarUrl,
            Content = announcement.Content,
            CreatedAtUtc = announcement.CreatedAtUtc
        });
    }

    private async Task<bool> IsClubAdminAsync(SpotClub club, Guid userId)
    {
        if (club.CreatedById == userId) return true;

        return await _context.ClubMemberships.AnyAsync(m =>
            m.ClubId == club.Id &&
            m.UserId == userId &&
            m.Status == ClubMembershipStatus.Approved &&
            m.Role == ClubRole.Admin);
    }

    private static bool IsClubAdminFromLoadedClub(SpotClub club, Guid userId)
    {
        if (club.CreatedById == userId) return true;

        return club.Memberships.Any(m =>
            m.UserId == userId &&
            m.Status == ClubMembershipStatus.Approved &&
            m.Role == ClubRole.Admin);
    }

    private static SpotClubDto MapToSpotClubDto(SpotClub club, Guid? currentUserId)
    {
        var currentMembership = currentUserId.HasValue
            ? club.Memberships.FirstOrDefault(m => m.UserId == currentUserId.Value)
            : null;

        var status = ClubMembershipStatus.None;
        var role = ClubRole.None;

        if (currentUserId.HasValue)
        {
            if (currentMembership != null)
            {
                status = currentMembership.Status;
                role = currentMembership.Status == ClubMembershipStatus.Approved
                    ? currentMembership.Role
                    : ClubRole.None;
            }
            else if (club.CreatedById == currentUserId.Value)
            {
                status = ClubMembershipStatus.Approved;
                role = ClubRole.Admin;
            }
        }

        var isAdmin = currentUserId.HasValue &&
            (role == ClubRole.Admin || club.CreatedById == currentUserId.Value);

        int? pendingRequestsCount = isAdmin
            ? club.Memberships.Count(m => m.Status == ClubMembershipStatus.Pending)
            : null;

        return new SpotClubDto
        {
            Id = club.Id,
            SpotId = club.SpotId,
            SpotName = club.Spot?.Name ?? string.Empty,
            Name = club.Name,
            Description = club.Description,
            ContactInfo = club.ContactInfo,
            InviteCode = club.InviteCode,
            Verified = club.Verified,
            AccessMode = club.AccessMode,
            CreatedById = club.CreatedById,
            CreatedByName = FormatUserDisplayName(club.CreatedBy),
            MembersCount = club.Memberships.Count(m => m.Status == ClubMembershipStatus.Approved),
            AnnouncementsCount = club.Announcements.Count,
            PendingRequestsCount = pendingRequestsCount,
            CurrentUserMembershipStatus = status,
            CurrentUserRole = role,
            CreatedAtUtc = club.CreatedAtUtc
        };
    }

    private async Task<string> GenerateUniqueInviteCodeAsync()
    {
        for (var attempt = 0; attempt < 10; attempt++)
        {
            var code = "PWR-" + RandomNumberGenerator.GetString(InviteCodeAlphabet, 6);
            if (!await _context.SpotClubs.AnyAsync(c => c.InviteCode == code))
            {
                return code;
            }
        }

        return "PWR-" + Guid.NewGuid().ToString("N")[..8].ToUpperInvariant();
    }

    private static string FormatUserDisplayName(ApplicationUser? user)
    {
        if (user == null) return string.Empty;
        return !string.IsNullOrWhiteSpace(user.FullName)
            ? user.FullName
            : (user.UserName ?? string.Empty);
    }
}
