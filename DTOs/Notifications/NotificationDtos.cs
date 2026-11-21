using System.ComponentModel.DataAnnotations;

namespace KiteSocial.API.DTOs.Notifications;

public class RegisterDeviceTokenDto
{
    [Required]
    [MaxLength(512)]
    public string Token { get; set; } = string.Empty;

    [Required]
    [MaxLength(50)]
    public string Platform { get; set; } = string.Empty;
}

public class DeviceTokenResponseDto
{
    public Guid Id { get; set; }
    public string Token { get; set; } = string.Empty;
    public string Platform { get; set; } = string.Empty;
    public DateTime UpdatedAtUtc { get; set; }
}

public class NotificationDto
{
    public Guid Id { get; set; }
    public Guid? ActorUserId { get; set; }
    public string? ActorUserName { get; set; }
    public string? ActorAvatarUrl { get; set; }
    public string Type { get; set; } = string.Empty;
    public string Title { get; set; } = string.Empty;
    public string Body { get; set; } = string.Empty;
    public string? TargetId { get; set; }
    public bool IsRead { get; set; }
    public DateTime CreatedAtUtc { get; set; }
}

public class UpsertWindAlertDto
{
    [Range(1, 100)]
    public double MinWindKnots { get; set; }

    public bool Enabled { get; set; } = true;
}

public class SpotAlertSubscriptionDto
{
    public Guid Id { get; set; }
    public Guid SpotId { get; set; }
    public string SpotName { get; set; } = string.Empty;
    public double MinWindKnots { get; set; }
    public bool Enabled { get; set; }
    public DateTime UpdatedAtUtc { get; set; }
}

public class ReadAllNotificationsResponseDto
{
    public int MarkedAsReadCount { get; set; }
}
