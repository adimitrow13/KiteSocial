using System.ComponentModel.DataAnnotations;
using KiteSocial.API.Models.Entities;

namespace KiteSocial.API.DTOs.Users;

public class PublicUserProfileDto
{
    public Guid Id { get; set; }
    public string Username { get; set; } = string.Empty;
    public string FullName { get; set; } = string.Empty;
    public string? Bio { get; set; }
    public string? AvatarUrl { get; set; }
    public SkillLevel SkillLevel { get; set; }
    public Guid? HomeSpotId { get; set; }
    public string? HomeSpotName { get; set; }
    public int FollowersCount { get; set; }
    public int FollowingCount { get; set; }
    public int SessionsCount { get; set; }
    public double? MaxJumpHeightRecord { get; set; }
    public bool IsFollowedByCurrentUser { get; set; }
    public DateTime CreatedAtUtc { get; set; }
}

public class UpdateProfileDto
{
    [MaxLength(100)]
    public string? FullName { get; set; }

    [MaxLength(500)]
    public string? Bio { get; set; }

    public SkillLevel? SkillLevel { get; set; }

    public Guid? HomeSpotId { get; set; }

    [MaxLength(1000)]
    public string? AvatarUrl { get; set; }
}

public class FollowResponseDto
{
    public bool IsFollowing { get; set; }
    public int FollowersCount { get; set; }
}

public class UserSummaryDto
{
    public Guid Id { get; set; }
    public string Username { get; set; } = string.Empty;
    public string FullName { get; set; } = string.Empty;
    public string? AvatarUrl { get; set; }
    public SkillLevel SkillLevel { get; set; }
    public string? HomeSpotName { get; set; }
    public bool IsFollowedByCurrentUser { get; set; }
}
