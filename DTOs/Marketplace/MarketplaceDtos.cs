using System.ComponentModel.DataAnnotations;

namespace KiteSocial.API.DTOs.Marketplace;

public class CreateListingDto
{
    [Required]
    [MaxLength(150)]
    public string Title { get; set; } = string.Empty;

    [Required]
    [MaxLength(60)]
    public string Category { get; set; } = string.Empty;

    [Required]
    [MaxLength(60)]
    public string Condition { get; set; } = string.Empty;

    [Range(0.01, 1000000)]
    public decimal PriceBgn { get; set; }

    [Range(1990, 2100)]
    public int? Year { get; set; }

    [MaxLength(60)]
    public string? Size { get; set; }

    [Required]
    [MaxLength(120)]
    public string Location { get; set; } = string.Empty;

    [Required]
    [MaxLength(3000)]
    public string Description { get; set; } = string.Empty;

    public List<string>? ImageUrls { get; set; }
}

public class ListingDto
{
    public Guid Id { get; set; }
    public Guid SellerId { get; set; }
    public string SellerUsername { get; set; } = string.Empty;
    public string SellerFullName { get; set; } = string.Empty;
    public string? SellerAvatarUrl { get; set; }
    public string? SellerClubName { get; set; }
    public string Title { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
    public string Condition { get; set; } = string.Empty;
    public decimal PriceBgn { get; set; }
    public decimal PriceEur { get; set; }
    public int? Year { get; set; }
    public string? Size { get; set; }
    public string Location { get; set; } = string.Empty;
    public List<string> ImageUrls { get; set; } = new();
    public bool IsSold { get; set; }
    public bool IsSavedByCurrentUser { get; set; }
    public int InquiriesCount { get; set; }
    public DateTime CreatedAtUtc { get; set; }
}

public class ListingDetailDto : ListingDto
{
    public string Description { get; set; } = string.Empty;
    public DateTime? UpdatedAtUtc { get; set; }
}

public class UpdateListingSoldDto
{
    public bool? IsSold { get; set; }
}

public class SaveListingResponseDto
{
    public Guid ListingId { get; set; }
    public bool IsSaved { get; set; }
}

public class CreateInquiryDto
{
    [Required]
    [MaxLength(2000)]
    public string Message { get; set; } = string.Empty;
}

public class InquiryDto
{
    public Guid Id { get; set; }
    public Guid ListingId { get; set; }
    public Guid SenderId { get; set; }
    public string SenderUsername { get; set; } = string.Empty;
    public string SenderFullName { get; set; } = string.Empty;
    public string? SenderAvatarUrl { get; set; }
    public string Message { get; set; } = string.Empty;
    public DateTime CreatedAtUtc { get; set; }
}
