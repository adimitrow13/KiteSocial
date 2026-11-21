namespace KiteSocial.API.Models.Entities;

public class UserFollow
{
    public Guid Id { get; set; } = Guid.NewGuid();

    public Guid FollowerId { get; set; }
    public ApplicationUser Follower { get; set; } = null!;

    public Guid FolloweeId { get; set; }
    public ApplicationUser Followee { get; set; } = null!;

    public DateTime CreatedAtUtc { get; set; } = DateTime.UtcNow;
}
