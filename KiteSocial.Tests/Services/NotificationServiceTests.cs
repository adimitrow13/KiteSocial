using KiteSocial.API.DTOs.Notifications;
using KiteSocial.API.Models.Entities;
using KiteSocial.API.Services;
using KiteSocial.Tests.Common;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace KiteSocial.Tests.Services;

public class NotificationServiceTests
{
    [Fact]
    public async Task GetAndMarkAllAsRead_ShouldReturnOrderedNotificationsAndMarkOnlyUserUnread()
    {
        using var db = TestDbContextFactory.Create();
        var userId = Guid.NewGuid();
        var otherUserId = Guid.NewGuid();
        var actorId = Guid.NewGuid();

        db.Users.AddRange(
            new ApplicationUser { Id = userId, UserName = "user1", FullName = "User One" },
            new ApplicationUser { Id = otherUserId, UserName = "user2", FullName = "User Two" },
            new ApplicationUser { Id = actorId, UserName = "actor", FullName = "Actor", AvatarUrl = "https://cdn.example.com/a.jpg" });

        var olderTime = DateTime.UtcNow.AddMinutes(-10);
        var newerTime = DateTime.UtcNow;

        db.Notifications.AddRange(
            new Notification
            {
                UserId = userId,
                ActorUserId = actorId,
                Type = "Like",
                Title = "Older Like",
                Body = "Liked post 1",
                TargetId = "post-1",
                IsRead = false,
                CreatedAtUtc = olderTime
            },
            new Notification
            {
                UserId = userId,
                ActorUserId = actorId,
                Type = "Comment",
                Title = "Newer Comment",
                Body = "Commented on post 2",
                TargetId = "post-2",
                IsRead = false,
                CreatedAtUtc = newerTime
            },
            new Notification
            {
                UserId = otherUserId,
                Type = "System",
                Title = "Other User",
                Body = "Should remain unread",
                IsRead = false,
                CreatedAtUtc = newerTime
            });
        await db.SaveChangesAsync();

        var service = new NotificationService(db);

        var list = (await service.GetUserNotificationsAsync(userId)).ToList();
        Assert.Equal(2, list.Count);
        Assert.Equal("Newer Comment", list[0].Title);
        Assert.Equal("actor", list[0].ActorUserName);
        Assert.Equal("Older Like", list[1].Title);
        Assert.False(list[0].IsRead);

        var readRes = await service.MarkAllAsReadAsync(userId);
        Assert.Equal(2, readRes.MarkedAsReadCount);

        var secondReadRes = await service.MarkAllAsReadAsync(userId);
        Assert.Equal(0, secondReadRes.MarkedAsReadCount);

        var otherStillUnread = await db.Notifications.SingleAsync(n => n.UserId == otherUserId);
        Assert.False(otherStillUnread.IsRead);
    }

    [Fact]
    public async Task UpsertDeviceTokenAsync_ShouldInsertAndUpdateWithoutDuplicates()
    {
        using var db = TestDbContextFactory.Create();
        var userId = Guid.NewGuid();
        db.Users.Add(new ApplicationUser { Id = userId, UserName = "mobile", FullName = "Mobile Rider" });
        await db.SaveChangesAsync();

        var service = new NotificationService(db);

        var first = await service.UpsertDeviceTokenAsync(userId, new RegisterDeviceTokenDto
        {
            Token = " fcm-token-123 ",
            Platform = "IOS"
        });
        Assert.Equal("fcm-token-123", first.Token);
        Assert.Equal("ios", first.Platform);

        var second = await service.UpsertDeviceTokenAsync(userId, new RegisterDeviceTokenDto
        {
            Token = "fcm-token-123",
            Platform = "Android"
        });
        Assert.Equal(first.Id, second.Id);
        Assert.Equal("android", second.Platform);
        Assert.Equal(1, await db.DeviceTokens.CountAsync());
    }

    [Fact]
    public async Task UpsertWindAlertAsync_ShouldReturnNullWhenSpotMissing_AndUpsertWhenSpotExists()
    {
        using var db = TestDbContextFactory.Create();
        var userId = Guid.NewGuid();
        var spot = new Spot { Id = Guid.NewGuid(), Name = "Burgas North", Country = "Bulgaria" };
        db.Users.Add(new ApplicationUser { Id = userId, UserName = "windwatcher", FullName = "Wind Watcher" });
        db.Spots.Add(spot);
        await db.SaveChangesAsync();

        var service = new NotificationService(db);

        var missing = await service.UpsertWindAlertAsync(userId, Guid.NewGuid(), new UpsertWindAlertDto
        {
            MinWindKnots = 18,
            Enabled = true
        });
        Assert.Null(missing);

        var created = await service.UpsertWindAlertAsync(userId, spot.Id, new UpsertWindAlertDto
        {
            MinWindKnots = 18,
            Enabled = true
        });
        Assert.NotNull(created);
        Assert.Equal(spot.Id, created.SpotId);
        Assert.Equal("Burgas North", created.SpotName);
        Assert.Equal(18, created.MinWindKnots);
        Assert.True(created.Enabled);

        var updated = await service.UpsertWindAlertAsync(userId, spot.Id, new UpsertWindAlertDto
        {
            MinWindKnots = 24,
            Enabled = false
        });
        Assert.NotNull(updated);
        Assert.Equal(created.Id, updated.Id);
        Assert.Equal(24, updated.MinWindKnots);
        Assert.False(updated.Enabled);
        Assert.Equal(1, await db.SpotAlertSubscriptions.CountAsync());
    }
}
