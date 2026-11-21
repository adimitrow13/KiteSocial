using System.Text.Json.Serialization;

namespace KiteSocial.API.Models.Entities;

[JsonConverter(typeof(JsonStringEnumConverter))]
public enum ClubAccessMode
{
    Open = 0,
    ApprovalRequired = 1
}

public class SpotClub
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid SpotId { get; set; }
    public Spot Spot { get; set; } = null!;

    public string Name { get; set; } = string.Empty;
    public string? Description { get; set; }
    public string? ContactInfo { get; set; }
    public string InviteCode { get; set; } = string.Empty;
    public bool Verified { get; set; } = true;
    public ClubAccessMode AccessMode { get; set; } = ClubAccessMode.Open;

    public Guid CreatedById { get; set; }
    public ApplicationUser CreatedBy { get; set; } = null!;

    public DateTime CreatedAtUtc { get; set; } = DateTime.UtcNow;

    public ICollection<ClubMembership> Memberships { get; set; } = new List<ClubMembership>();
    public ICollection<ClubAnnouncement> Announcements { get; set; } = new List<ClubAnnouncement>();
    public ICollection<ChatMessage> ChatMessages { get; set; } = new List<ChatMessage>();
}
