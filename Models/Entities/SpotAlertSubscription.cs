namespace KiteSocial.API.Models.Entities;

public class SpotAlertSubscription
{
    public Guid Id { get; set; } = Guid.NewGuid();

    public Guid UserId { get; set; }
    public ApplicationUser User { get; set; } = null!;

    public Guid SpotId { get; set; }
    public Spot Spot { get; set; } = null!;

    public double MinWindKnots { get; set; }
    public bool Enabled { get; set; } = true;

    public DateTime CreatedAtUtc { get; set; } = DateTime.UtcNow;
    public DateTime UpdatedAtUtc { get; set; } = DateTime.UtcNow;
}
