using System.Text.Json.Serialization;

namespace KiteSocial.API.Models.Entities;

[JsonConverter(typeof(JsonStringEnumConverter))]
public enum ClubMembershipStatus
{
    None = 0,
    Pending = 1,
    Approved = 2,
    Rejected = 3
}

[JsonConverter(typeof(JsonStringEnumConverter))]
public enum ClubRole
{
    None = 0,
    Member = 1,
    Admin = 2
}

public class ClubMembership
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid ClubId { get; set; }
    public SpotClub Club { get; set; } = null!;

    public Guid UserId { get; set; }
    public ApplicationUser User { get; set; } = null!;

    public ClubRole Role { get; set; } = ClubRole.Member;
    public ClubMembershipStatus Status { get; set; } = ClubMembershipStatus.Pending;

    public DateTime CreatedAtUtc { get; set; } = DateTime.UtcNow;
    public DateTime? UpdatedAtUtc { get; set; }
}
