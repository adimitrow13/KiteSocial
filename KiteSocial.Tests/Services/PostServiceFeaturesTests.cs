using KiteSocial.API.DTOs.Comments;
using KiteSocial.API.DTOs.Posts;
using KiteSocial.API.Models.Entities;
using KiteSocial.API.Services;
using KiteSocial.Tests.Common;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace KiteSocial.Tests.Services;

public class PostServiceFeaturesTests
{
    [Fact]
    public async Task GetPostsAsync_WithFollowingScope_ShouldFilterToSelfAndFollowees()
    {
        using var db = TestDbContextFactory.Create();
        var meId = Guid.NewGuid();
        var friendId = Guid.NewGuid();
        var strangerId = Guid.NewGuid();

        db.Users.AddRange(
            new ApplicationUser { Id = meId, UserName = "me", FullName = "Me" },
            new ApplicationUser { Id = friendId, UserName = "friend", FullName = "Friend" },
            new ApplicationUser { Id = strangerId, UserName = "stranger", FullName = "Stranger" });

        db.UserFollows.Add(new UserFollow { FollowerId = meId, FolloweeId = friendId });
        db.Posts.AddRange(
            new Post { UserId = meId, Content = "My post", CreatedAtUtc = DateTime.UtcNow.AddMinutes(-1) },
            new Post { UserId = friendId, Content = "Friend post", CreatedAtUtc = DateTime.UtcNow },
            new Post { UserId = strangerId, Content = "Stranger post", CreatedAtUtc = DateTime.UtcNow.AddMinutes(1) });
        await db.SaveChangesAsync();

        var service = new PostService(db);

        var all = (await service.GetPostsAsync(null, null, 1, 20, meId, "all")).ToList();
        Assert.Equal(3, all.Count);

        var following = (await service.GetPostsAsync(null, null, 1, 20, meId, "following")).ToList();
        Assert.Equal(2, following.Count);
        Assert.DoesNotContain(following, p => p.UserId == strangerId);
    }

    [Fact]
    public async Task CreatePostAndInteractions_ShouldPersistMediaItemsAndCreateNotifications()
    {
        using var db = TestDbContextFactory.Create();
        var authorId = Guid.NewGuid();
        var likerId = Guid.NewGuid();
        db.Users.AddRange(
            new ApplicationUser { Id = authorId, UserName = "author", FullName = "Author" },
            new ApplicationUser { Id = likerId, UserName = "liker", FullName = "Liker" });
        await db.SaveChangesAsync();

        var service = new PostService(db);

        var (created, error) = await service.CreatePostAsync(new CreatePostDto
        {
            Content = "Multi-media session",
            MediaItems = new List<PostMediaDto>
            {
                new() { Url = "https://cdn.example.com/2.jpg", MediaType = "image", Order = 2 },
                new() { Url = "https://cdn.example.com/1.jpg", MediaType = "image", Order = 1 }
            }
        }, authorId);

        Assert.Null(error);
        Assert.NotNull(created);
        Assert.Equal(2, created.MediaItems.Count);
        Assert.Equal("https://cdn.example.com/1.jpg", created.MediaItems[0].Url);
        Assert.Equal("https://cdn.example.com/1.jpg", created.MediaUrl);

        await service.ToggleLikeAsync(created.Id, likerId);
        await service.AddCommentAsync(created.Id, new CreateCommentDto { Content = "Sick!" }, likerId);

        var notifications = await db.Notifications.Where(n => n.UserId == authorId).ToListAsync();
        Assert.Equal(2, notifications.Count);
        Assert.Contains(notifications, n => n.Type == "Like");
        Assert.Contains(notifications, n => n.Type == "Comment");
    }
}
