using KiteSocial.API.DTOs.Marketplace;

namespace KiteSocial.API.Services.Interfaces;

public enum ListingActionResult
{
    Success,
    NotFound,
    Forbidden
}

public interface IListingService
{
    Task<IEnumerable<ListingDto>> GetListingsAsync(
        string? category,
        string? condition,
        string? search,
        bool onlySaved,
        Guid? currentUserId);

    Task<ListingDetailDto?> GetListingByIdAsync(Guid id, Guid? currentUserId);
    Task<ListingDetailDto> CreateListingAsync(CreateListingDto dto, Guid userId);
    Task<(ListingActionResult Result, ListingDetailDto? Listing)> ToggleSoldAsync(Guid id, Guid userId, bool? isSold = null);
    Task<ListingActionResult> DeleteListingAsync(Guid id, Guid userId);
    Task<SaveListingResponseDto?> ToggleSaveAsync(Guid id, Guid userId);
    Task<InquiryDto?> CreateInquiryAsync(Guid id, CreateInquiryDto dto, Guid userId);
    Task<(ListingActionResult Result, IEnumerable<InquiryDto>? Inquiries)> GetInquiriesAsync(Guid id, Guid userId);
}
