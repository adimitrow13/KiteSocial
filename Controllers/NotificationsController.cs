using System.Security.Claims;
using KiteSocial.API.DTOs.Notifications;
using KiteSocial.API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace KiteSocial.API.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public class NotificationsController : ControllerBase
{
    private readonly INotificationService _notificationService;

    public NotificationsController(INotificationService notificationService)
    {
        _notificationService = notificationService;
    }

    [HttpPost("/api/devices/token")]
    public async Task<ActionResult<DeviceTokenResponseDto>> RegisterDeviceToken([FromBody] RegisterDeviceTokenDto dto)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        var result = await _notificationService.UpsertDeviceTokenAsync(userId.Value, dto);
        return Ok(result);
    }

    [HttpGet]
    public async Task<ActionResult<IEnumerable<NotificationDto>>> GetNotifications()
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        var notifications = await _notificationService.GetUserNotificationsAsync(userId.Value);
        return Ok(notifications);
    }

    [HttpPost("read-all")]
    public async Task<ActionResult<ReadAllNotificationsResponseDto>> MarkAllAsRead()
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        var result = await _notificationService.MarkAllAsReadAsync(userId.Value);
        return Ok(result);
    }

    [HttpPut("wind-alerts/{spotId:guid}")]
    public async Task<ActionResult<SpotAlertSubscriptionDto>> UpsertWindAlert(
        Guid spotId,
        [FromBody] UpsertWindAlertDto dto)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        var result = await _notificationService.UpsertWindAlertAsync(userId.Value, spotId, dto);
        if (result == null)
        {
            return NotFound(new { Message = "Spot not found." });
        }

        return Ok(result);
    }

    private Guid? GetCurrentUserId()
    {
        var userIdStr = User?.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(userIdStr, out var userId) ? userId : null;
    }
}
