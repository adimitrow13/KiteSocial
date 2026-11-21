namespace KiteSocial.API.Models.Entities;

public class MarketplaceListing
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid SellerId { get; set; }
    public ApplicationUser Seller { get; set; } = null!;

    public string Title { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
    public string Condition { get; set; } = string.Empty;
    public decimal PriceBgn { get; set; }
    public int? Year { get; set; }
    public string? Size { get; set; }
    public string Location { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
    public List<string> ImageUrls { get; set; } = new();
    public bool IsSold { get; set; }

    public DateTime CreatedAtUtc { get; set; } = DateTime.UtcNow;
    public DateTime? UpdatedAtUtc { get; set; }

    public ICollection<SavedListing> SavedListings { get; set; } = new List<SavedListing>();
    public ICollection<ListingInquiry> Inquiries { get; set; } = new List<ListingInquiry>();
}
