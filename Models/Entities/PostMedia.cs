namespace KiteSocial.API.Models.Entities;

public class PostMedia
{
    public Guid Id { get; set; } = Guid.NewGuid();

    public Guid PostId { get; set; }
    public Post Post { get; set; } = null!;

    public string Url { get; set; } = string.Empty;
    public string? ThumbnailUrl { get; set; }
    public string MediaType { get; set; } = "image";
    public int Order { get; set; }
}
