using KiteSocial.API.Data;
using KiteSocial.API.DTOs.Notifications;
using KiteSocial.API.Models.Entities;
using KiteSocial.API.Services.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace KiteSocial.API.Services;

public class NotificationService : INotificationService
{
    private readonly KiteSocialDbContext _context;

    public NotificationService(KiteSocialDbContext context)
    {
        _context = context;
    }

    public async Task<DeviceTokenResponseDto> UpsertDeviceTokenAsync(Guid userId, RegisterDeviceTokenDto dto)
    {
        var normalizedToken = dto.Token.Trim();
        var normalizedPlatform = dto.Platform.Trim().ToLowerInvariant();
        var now = DateTime.UtcNow;

        var existing = await _context.DeviceTokens
            .FirstOrDefaultAsync(dt => dt.UserId == userId && dt.Token == normalizedToken);

        if (existing != null)
        {
            existing.Platform = normalizedPlatform;
            existing.UpdatedAtUtc = now;
        }
        else
        {
            existing = new DeviceToken
            {
                UserId = userId,
                Token = normalizedToken,
                Platform = normalizedPlatform,
                CreatedAtUtc = now,
                UpdatedAtUtc = now
            };
            _context.DeviceTokens.Add(existing);
        }

        await _context.SaveChangesAsync();

        return new DeviceTokenResponseDto
        {
            Id = existing.Id,
            Token = existing.Token,
            Platform = existing.Platform,
            UpdatedAtUtc = existing.UpdatedAtUtc
        };
    }

    public async Task<IEnumerable<NotificationDto>> GetUserNotificationsAsync(Guid userId)
    {
        return await _context.Notifications
            .Include(n => n.ActorUser)
            .AsNoTracking()
            .Where(n => n.UserId == userId)
            .OrderByDescending(n => n.CreatedAtUtc)
            .Take(100)
            .Select(n => new NotificationDto
            {
                Id = n.Id,
                ActorUserId = n.ActorUserId,
                ActorUserName = n.ActorUser != null ? n.ActorUser.UserName : null,
                ActorAvatarUrl = n.ActorUser != null ? n.ActorUser.AvatarUrl : null,
                Type = n.Type,
                Title = n.Title,
                Body = n.Body,
                TargetId = n.TargetId,
                IsRead = n.IsRead,
                CreatedAtUtc = n.CreatedAtUtc
            })
            .ToListAsync();
    }

    public async Task<ReadAllNotificationsResponseDto> MarkAllAsReadAsync(Guid userId)
    {
        var unreadNotifications = await _context.Notifications
            .Where(n => n.UserId == userId && !n.IsRead)
            .ToListAsync();

        foreach (var notification in unreadNotifications)
        {
            notification.IsRead = true;
        }

        if (unreadNotifications.Count > 0)
        {
            await _context.SaveChangesAsync();
        }

        return new ReadAllNotificationsResponseDto
        {
            MarkedAsReadCount = unreadNotifications.Count
        };
    }

    public async Task<SpotAlertSubscriptionDto?> UpsertWindAlertAsync(Guid userId, Guid spotId, UpsertWindAlertDto dto)
    {
        var spot = await _context.Spots
            .AsNoTracking()
            .FirstOrDefaultAsync(s => s.Id == spotId);

        if (spot == null)
        {
            return null;
        }

        var now = DateTime.UtcNow;
        var existing = await _context.SpotAlertSubscriptions
            .FirstOrDefaultAsync(s => s.UserId == userId && s.SpotId == spotId);

        if (existing != null)
        {
            existing.MinWindKnots = dto.MinWindKnots;
            existing.Enabled = dto.Enabled;
            existing.UpdatedAtUtc = now;
        }
        else
        {
            existing = new SpotAlertSubscription
            {
                UserId = userId,
                SpotId = spotId,
                MinWindKnots = dto.MinWindKnots,
                Enabled = dto.Enabled,
                CreatedAtUtc = now,
                UpdatedAtUtc = now
            };
            _context.SpotAlertSubscriptions.Add(existing);
        }

        await _context.SaveChangesAsync();

        return new SpotAlertSubscriptionDto
        {
            Id = existing.Id,
            SpotId = spot.Id,
            SpotName = spot.Name,
            MinWindKnots = existing.MinWindKnots,
            Enabled = existing.Enabled,
            UpdatedAtUtc = existing.UpdatedAtUtc
        };
    }
}
