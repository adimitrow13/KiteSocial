using KiteSocial.API.DTOs.Users;
using KiteSocial.API.Models.Entities;
using KiteSocial.API.Services;
using KiteSocial.API.Services.Interfaces;
using KiteSocial.Tests.Common;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace KiteSocial.Tests.Services;

public class UserServiceTests
{
    [Fact]
    public async Task FollowAndUnfollowUserAsync_ShouldUpdateCountsAndCreateNotification()
    {
        using var db = TestDbContextFactory.Create();
        var followerId = Guid.NewGuid();
        var followeeId = Guid.NewGuid();
        db.Users.AddRange(
            new ApplicationUser { Id = followerId, UserName = "alice", FullName = "Alice" },
            new ApplicationUser { Id = followeeId, UserName = "bob", FullName = "Bob" });
        await db.SaveChangesAsync();

        var service = new UserService(db);

        var followResult = await service.FollowUserAsync(followerId, followeeId);
        Assert.Equal(FollowOperationStatus.Success, followResult.Status);
        Assert.NotNull(followResult.Data);
        Assert.True(followResult.Data.IsFollowing);
        Assert.Equal(1, followResult.Data.FollowersCount);

        var secondFollow = await service.FollowUserAsync(followerId, followeeId);
        Assert.Equal(FollowOperationStatus.Success, secondFollow.Status);
        Assert.Equal(1, secondFollow.Data!.FollowersCount);
        Assert.Equal(1, await db.UserFollows.CountAsync());
        Assert.Equal(1, await db.Notifications.CountAsync(n => n.UserId == followeeId && n.Type == "Follow"));

        var unfollowResult = await service.UnfollowUserAsync(followerId, followeeId);
        Assert.Equal(FollowOperationStatus.Success, unfollowResult.Status);
        Assert.NotNull(unfollowResult.Data);
        Assert.False(unfollowResult.Data.IsFollowing);
        Assert.Equal(0, unfollowResult.Data.FollowersCount);
    }

    [Fact]
    public async Task FollowAndUnfollowUserAsync_ShouldPreventSelfFollow()
    {
        using var db = TestDbContextFactory.Create();
        var userId = Guid.NewGuid();
        db.Users.Add(new ApplicationUser { Id = userId, UserName = "solo", FullName = "Solo" });
        await db.SaveChangesAsync();

        var service = new UserService(db);

        var followSelf = await service.FollowUserAsync(userId, userId);
        Assert.Equal(FollowOperationStatus.SelfFollowNotAllowed, followSelf.Status);
        Assert.Equal("You cannot follow yourself.", followSelf.ErrorMessage);

        var unfollowSelf = await service.UnfollowUserAsync(userId, userId);
        Assert.Equal(FollowOperationStatus.SelfFollowNotAllowed, unfollowSelf.Status);
        Assert.Equal("You cannot unfollow yourself.", unfollowSelf.ErrorMessage);
    }

    [Fact]
    public async Task GetPublicProfileAsync_ShouldReturnCountsRecordsAndFollowStatus()
    {
        using var db = TestDbContextFactory.Create();
        var spot = new Spot { Id = Guid.NewGuid(), Name = "Gradina", Country = "Bulgaria" };
        var riderId = Guid.NewGuid();
        var viewerId = Guid.NewGuid();
        var thirdId = Guid.NewGuid();

        db.Spots.Add(spot);
        db.Users.AddRange(
            new ApplicationUser
            {
                Id = riderId,
                UserName = "rider",
                FullName = "Pro Rider",
                Bio = "Big air",
                SkillLevel = SkillLevel.Pro,
                HomeSpotId = spot.Id
            },
            new ApplicationUser { Id = viewerId, UserName = "viewer", FullName = "Viewer" },
            new ApplicationUser { Id = thirdId, UserName = "third", FullName = "Third" });

        db.UserFollows.AddRange(
            new UserFollow { FollowerId = viewerId, FolloweeId = riderId },
            new UserFollow { FollowerId = riderId, FolloweeId = thirdId });

        db.KiteSessions.AddRange(
            new KiteSession { UserId = riderId, SpotId = spot.Id, DurationMinutes = 60, MaxJumpHeightMeters = 9.4 },
            new KiteSession { UserId = riderId, SpotId = spot.Id, DurationMinutes = 45, MaxJumpHeightMeters = 14.2 });

        await db.SaveChangesAsync();

        var service = new UserService(db);

        var profile = await service.GetPublicProfileAsync(riderId, viewerId);
        Assert.NotNull(profile);
        Assert.Equal("rider", profile.Username);
        Assert.Equal("Gradina", profile.HomeSpotName);
        Assert.Equal(1, profile.FollowersCount);
        Assert.Equal(1, profile.FollowingCount);
        Assert.Equal(2, profile.SessionsCount);
        Assert.Equal(14.2, profile.MaxJumpHeightRecord);
        Assert.True(profile.IsFollowedByCurrentUser);

        var anonProfile = await service.GetPublicProfileAsync(riderId, null);
        Assert.NotNull(anonProfile);
        Assert.False(anonProfile.IsFollowedByCurrentUser);
    }

    [Fact]
    public async Task UpdateProfileAsync_ShouldUpdateFields_AndValidateHomeSpot()
    {
        using var db = TestDbContextFactory.Create();
        var spot = new Spot { Id = Guid.NewGuid(), Name = "Lozenets", Country = "Bulgaria" };
        var userId = Guid.NewGuid();
        db.Spots.Add(spot);
        db.Users.Add(new ApplicationUser
        {
            Id = userId,
            UserName = "kiter",
            Email = "kiter@example.com",
            FullName = "Old Name",
            SkillLevel = SkillLevel.Beginner
        });
        await db.SaveChangesAsync();

        var service = new UserService(db);

        var invalidSpot = await service.UpdateProfileAsync(userId, new UpdateProfileDto
        {
            FullName = "New Name",
            HomeSpotId = Guid.NewGuid()
        });
        Assert.Null(invalidSpot.User);
        Assert.Equal("Referenced home spot does not exist.", invalidSpot.ErrorMessage);

        var (updated, error) = await service.UpdateProfileAsync(userId, new UpdateProfileDto
        {
            FullName = "  Updated Kiter ",
            Bio = " Foil & Big Air ",
            SkillLevel = SkillLevel.Advanced,
            HomeSpotId = spot.Id,
            AvatarUrl = "https://cdn.example.com/avatar.jpg"
        });

        Assert.Null(error);
        Assert.NotNull(updated);
        Assert.Equal("Updated Kiter", updated.FullName);
        Assert.Equal("Foil & Big Air", updated.Bio);
        Assert.Equal(SkillLevel.Advanced, updated.SkillLevel);
        Assert.Equal(spot.Id, updated.HomeSpotId);
        Assert.Equal("Lozenets", updated.HomeSpotName);
        Assert.Equal("https://cdn.example.com/avatar.jpg", updated.AvatarUrl);
    }
}
