using System.ComponentModel.DataAnnotations;
using KiteSocial.API.Models.Entities;

namespace KiteSocial.API.DTOs.Chat;

public class SendChatMessageDto
{
    [Required]
    [MaxLength(2000)]
    public string Content { get; set; } = string.Empty;

    [MaxLength(1000)]
    public string? MediaUrl { get; set; }
}

public class ChatMessageDto
{
    public Guid Id { get; set; }
    public ChatChannelType ChannelType { get; set; }
    public string ChannelKey { get; set; } = string.Empty;
    public Guid? ClubId { get; set; }
    public Guid UserId { get; set; }
    public string UserName { get; set; } = string.Empty;
    public string UserFullName { get; set; } = string.Empty;
    public string? UserAvatarUrl { get; set; }
    public string Content { get; set; } = string.Empty;
    public string? MediaUrl { get; set; }
    public DateTime CreatedAtUtc { get; set; }
}
