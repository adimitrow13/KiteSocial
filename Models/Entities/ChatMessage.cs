using System.Text.Json.Serialization;

namespace KiteSocial.API.Models.Entities;

[JsonConverter(typeof(JsonStringEnumConverter))]
public enum ChatChannelType
{
    Country = 1,
    Club = 2
}

public class ChatMessage
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public ChatChannelType ChannelType { get; set; }
    public string ChannelKey { get; set; } = string.Empty;

    public Guid? ClubId { get; set; }
    public SpotClub? Club { get; set; }

    public Guid UserId { get; set; }
    public ApplicationUser User { get; set; } = null!;

    public string Content { get; set; } = string.Empty;
    public string? MediaUrl { get; set; }
    public DateTime CreatedAtUtc { get; set; } = DateTime.UtcNow;
}
