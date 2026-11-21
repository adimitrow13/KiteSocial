using System.ComponentModel.DataAnnotations;
using KiteSocial.API.Models.Entities;

namespace KiteSocial.API.DTOs.Clubs;

public class CreateSpotClubDto
{
    [Required]
    public Guid SpotId { get; set; }

    [Required]
    [MaxLength(150)]
    public string Name { get; set; } = string.Empty;

    [MaxLength(1500)]
    public string? Description { get; set; }

    [MaxLength(300)]
    public string? ContactInfo { get; set; }

    public ClubAccessMode AccessMode { get; set; } = ClubAccessMode.Open;
}

public class SpotClubDto
{
    public Guid Id { get; set; }
    public Guid SpotId { get; set; }
    public string SpotName { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public string? Description { get; set; }
    public string? ContactInfo { get; set; }
    public string InviteCode { get; set; } = string.Empty;
    public bool Verified { get; set; }
    public ClubAccessMode AccessMode { get; set; }
    public Guid CreatedById { get; set; }
    public string CreatedByName { get; set; } = string.Empty;
    public int MembersCount { get; set; }
    public int AnnouncementsCount { get; set; }
    public int? PendingRequestsCount { get; set; }
    public ClubMembershipStatus CurrentUserMembershipStatus { get; set; } = ClubMembershipStatus.None;
    public ClubRole CurrentUserRole { get; set; } = ClubRole.None;
    public DateTime CreatedAtUtc { get; set; }
}

public class ClubJoinResponseDto
{
    public Guid ClubId { get; set; }
    public ClubMembershipStatus Status { get; set; }
    public ClubRole Role { get; set; }
    public int MembersCount { get; set; }
    public string Message { get; set; } = string.Empty;
}

public class ClubMemberRequestDto
{
    public Guid Id { get; set; }
    public Guid ClubId { get; set; }
    public Guid UserId { get; set; }
    public string Username { get; set; } = string.Empty;
    public string FullName { get; set; } = string.Empty;
    public string? AvatarUrl { get; set; }
    public SkillLevel SkillLevel { get; set; }
    public ClubMembershipStatus Status { get; set; }
    public DateTime CreatedAtUtc { get; set; }
}

public class ReviewClubRequestDto
{
    public bool Approve { get; set; }
}

public class UpdateClubAccessModeDto
{
    [Required]
    public ClubAccessMode AccessMode { get; set; }
}

public class CreateClubAnnouncementDto
{
    [Required]
    [MaxLength(2000)]
    public string Content { get; set; } = string.Empty;
}

public class ClubAnnouncementDto
{
    public Guid Id { get; set; }
    public Guid ClubId { get; set; }
    public Guid AuthorId { get; set; }
    public string AuthorName { get; set; } = string.Empty;
    public string? AuthorAvatarUrl { get; set; }
    public string Content { get; set; } = string.Empty;
    public DateTime CreatedAtUtc { get; set; }
}
