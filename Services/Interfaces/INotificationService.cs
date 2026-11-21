using KiteSocial.API.DTOs.Notifications;

namespace KiteSocial.API.Services.Interfaces;

public interface INotificationService
{
    Task<DeviceTokenResponseDto> UpsertDeviceTokenAsync(Guid userId, RegisterDeviceTokenDto dto);
    Task<IEnumerable<NotificationDto>> GetUserNotificationsAsync(Guid userId);
    Task<ReadAllNotificationsResponseDto> MarkAllAsReadAsync(Guid userId);
    Task<SpotAlertSubscriptionDto?> UpsertWindAlertAsync(Guid userId, Guid spotId, UpsertWindAlertDto dto);
}
