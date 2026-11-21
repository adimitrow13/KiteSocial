using KiteSocial.API.Data;
using KiteSocial.API.DTOs.Marketplace;
using KiteSocial.API.Models.Entities;
using KiteSocial.API.Services.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace KiteSocial.API.Services;

public class ListingService : IListingService
{
    private const decimal BgnToEurRate = 1.95583m;
    private readonly KiteSocialDbContext _context;

    public ListingService(KiteSocialDbContext context)
    {
        _context = context;
    }

    public async Task<IEnumerable<ListingDto>> GetListingsAsync(
        string? category,
        string? condition,
        string? search,
        bool onlySaved,
        Guid? currentUserId)
    {
        if (onlySaved && !currentUserId.HasValue)
        {
            return Array.Empty<ListingDto>();
        }

        var query = _context.MarketplaceListings
            .Include(l => l.Seller)
            .Include(l => l.SavedListings)
            .Include(l => l.Inquiries)
            .AsNoTracking()
            .AsQueryable();

        if (onlySaved && currentUserId.HasValue)
        {
            query = query.Where(l => l.SavedListings.Any(s => s.UserId == currentUserId.Value));
        }

        var items = await query
            .OrderByDescending(l => l.CreatedAtUtc)
            .ToListAsync();

        if (!string.IsNullOrWhiteSpace(category) &&
            !category.Trim().Equals("Всички", StringComparison.OrdinalIgnoreCase))
        {
            var catTrim = category.Trim();
            items = items
                .Where(l => l.Category.Equals(catTrim, StringComparison.OrdinalIgnoreCase))
                .ToList();
        }

        if (!string.IsNullOrWhiteSpace(condition) &&
            !condition.Trim().Equals("Всички", StringComparison.OrdinalIgnoreCase))
        {
            var condTrim = condition.Trim();
            if (condTrim.Equals("Употребявано", StringComparison.OrdinalIgnoreCase))
            {
                items = items
                    .Where(l => !l.Condition.Equals("Ново", StringComparison.OrdinalIgnoreCase))
                    .ToList();
            }
            else
            {
                items = items
                    .Where(l => l.Condition.Equals(condTrim, StringComparison.OrdinalIgnoreCase))
                    .ToList();
            }
        }

        if (!string.IsNullOrWhiteSpace(search))
        {
            var term = search.Trim();
            items = items
                .Where(l =>
                    l.Title.Contains(term, StringComparison.OrdinalIgnoreCase) ||
                    l.Description.Contains(term, StringComparison.OrdinalIgnoreCase) ||
                    l.Location.Contains(term, StringComparison.OrdinalIgnoreCase) ||
                    l.Category.Contains(term, StringComparison.OrdinalIgnoreCase) ||
                    (l.Size != null && l.Size.Contains(term, StringComparison.OrdinalIgnoreCase)))
                .ToList();
        }

        var sellerIds = items.Select(l => l.SellerId).Distinct().ToList();
        var clubNamesBySeller = await GetSellerClubNamesAsync(sellerIds);

        return items.Select(l =>
        {
            clubNamesBySeller.TryGetValue(l.SellerId, out var clubName);
            return MapToListingDto(l, currentUserId, clubName);
        }).ToList();
    }

    public async Task<ListingDetailDto?> GetListingByIdAsync(Guid id, Guid? currentUserId)
    {
        var listing = await _context.MarketplaceListings
            .Include(l => l.Seller)
            .Include(l => l.SavedListings)
            .Include(l => l.Inquiries)
            .AsNoTracking()
            .FirstOrDefaultAsync(l => l.Id == id);

        if (listing == null) return null;

        var clubNamesBySeller = await GetSellerClubNamesAsync(new[] { listing.SellerId });
        clubNamesBySeller.TryGetValue(listing.SellerId, out var clubName);

        return MapToListingDetailDto(listing, currentUserId, clubName);
    }

    public async Task<ListingDetailDto> CreateListingAsync(CreateListingDto dto, Guid userId)
    {
        var cleanedImages = (dto.ImageUrls ?? new List<string>())
            .Where(u => !string.IsNullOrWhiteSpace(u))
            .Select(u => u.Trim())
            .ToList();

        var listing = new MarketplaceListing
        {
            SellerId = userId,
            Title = dto.Title.Trim(),
            Category = dto.Category.Trim(),
            Condition = dto.Condition.Trim(),
            PriceBgn = dto.PriceBgn,
            Year = dto.Year,
            Size = string.IsNullOrWhiteSpace(dto.Size) ? null : dto.Size.Trim(),
            Location = dto.Location.Trim(),
            Description = dto.Description.Trim(),
            ImageUrls = cleanedImages,
            IsSold = false,
            CreatedAtUtc = DateTime.UtcNow
        };

        _context.MarketplaceListings.Add(listing);
        await _context.SaveChangesAsync();

        var seller = await _context.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId);

        var clubNamesBySeller = await GetSellerClubNamesAsync(new[] { userId });
        clubNamesBySeller.TryGetValue(userId, out var clubName);

        return MapToListingDetailDto(listing, userId, clubName, seller);
    }

    public async Task<(ListingActionResult Result, ListingDetailDto? Listing)> ToggleSoldAsync(
        Guid id,
        Guid userId,
        bool? isSold = null)
    {
        var listing = await _context.MarketplaceListings
            .Include(l => l.Seller)
            .Include(l => l.SavedListings)
            .Include(l => l.Inquiries)
            .FirstOrDefaultAsync(l => l.Id == id);

        if (listing == null) return (ListingActionResult.NotFound, null);
        if (listing.SellerId != userId) return (ListingActionResult.Forbidden, null);

        listing.IsSold = isSold ?? !listing.IsSold;
        listing.UpdatedAtUtc = DateTime.UtcNow;
        await _context.SaveChangesAsync();

        var clubNamesBySeller = await GetSellerClubNamesAsync(new[] { listing.SellerId });
        clubNamesBySeller.TryGetValue(listing.SellerId, out var clubName);

        return (ListingActionResult.Success, MapToListingDetailDto(listing, userId, clubName));
    }

    public async Task<ListingActionResult> DeleteListingAsync(Guid id, Guid userId)
    {
        var listing = await _context.MarketplaceListings
            .Include(l => l.SavedListings)
            .Include(l => l.Inquiries)
            .FirstOrDefaultAsync(l => l.Id == id);

        if (listing == null) return ListingActionResult.NotFound;
        if (listing.SellerId != userId) return ListingActionResult.Forbidden;

        if (listing.SavedListings.Count > 0)
        {
            _context.SavedListings.RemoveRange(listing.SavedListings);
        }

        if (listing.Inquiries.Count > 0)
        {
            _context.ListingInquiries.RemoveRange(listing.Inquiries);
        }

        _context.MarketplaceListings.Remove(listing);
        await _context.SaveChangesAsync();

        return ListingActionResult.Success;
    }

    public async Task<SaveListingResponseDto?> ToggleSaveAsync(Guid id, Guid userId)
    {
        var listingExists = await _context.MarketplaceListings.AnyAsync(l => l.Id == id);
        if (!listingExists) return null;

        var existingSave = await _context.SavedListings
            .FirstOrDefaultAsync(s => s.ListingId == id && s.UserId == userId);

        bool isSaved;
        if (existingSave != null)
        {
            _context.SavedListings.Remove(existingSave);
            isSaved = false;
        }
        else
        {
            _context.SavedListings.Add(new SavedListing
            {
                ListingId = id,
                UserId = userId,
                CreatedAtUtc = DateTime.UtcNow
            });
            isSaved = true;
        }

        await _context.SaveChangesAsync();

        return new SaveListingResponseDto
        {
            ListingId = id,
            IsSaved = isSaved
        };
    }

    public async Task<InquiryDto?> CreateInquiryAsync(Guid id, CreateInquiryDto dto, Guid userId)
    {
        var listingExists = await _context.MarketplaceListings.AnyAsync(l => l.Id == id);
        if (!listingExists) return null;

        var inquiry = new ListingInquiry
        {
            ListingId = id,
            SenderId = userId,
            Message = dto.Message.Trim(),
            CreatedAtUtc = DateTime.UtcNow
        };

        _context.ListingInquiries.Add(inquiry);
        await _context.SaveChangesAsync();

        var sender = await _context.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId);

        return new InquiryDto
        {
            Id = inquiry.Id,
            ListingId = inquiry.ListingId,
            SenderId = inquiry.SenderId,
            SenderUsername = sender?.UserName ?? string.Empty,
            SenderFullName = sender?.FullName ?? string.Empty,
            SenderAvatarUrl = sender?.AvatarUrl,
            Message = inquiry.Message,
            CreatedAtUtc = inquiry.CreatedAtUtc
        };
    }

    public async Task<(ListingActionResult Result, IEnumerable<InquiryDto>? Inquiries)> GetInquiriesAsync(
        Guid id,
        Guid userId)
    {
        var listing = await _context.MarketplaceListings.AsNoTracking().FirstOrDefaultAsync(l => l.Id == id);
        if (listing == null) return (ListingActionResult.NotFound, null);
        if (listing.SellerId != userId) return (ListingActionResult.Forbidden, null);

        var inquiries = await _context.ListingInquiries
            .Include(i => i.Sender)
            .AsNoTracking()
            .Where(i => i.ListingId == id)
            .OrderByDescending(i => i.CreatedAtUtc)
            .Select(i => new InquiryDto
            {
                Id = i.Id,
                ListingId = i.ListingId,
                SenderId = i.SenderId,
                SenderUsername = i.Sender != null ? (i.Sender.UserName ?? string.Empty) : string.Empty,
                SenderFullName = i.Sender != null ? i.Sender.FullName : string.Empty,
                SenderAvatarUrl = i.Sender != null ? i.Sender.AvatarUrl : null,
                Message = i.Message,
                CreatedAtUtc = i.CreatedAtUtc
            })
            .ToListAsync();

        return (ListingActionResult.Success, inquiries);
    }

    private async Task<Dictionary<Guid, string>> GetSellerClubNamesAsync(IEnumerable<Guid> sellerIds)
    {
        var ids = sellerIds.Distinct().ToList();
        if (ids.Count == 0) return new Dictionary<Guid, string>();

        var memberships = await _context.ClubMemberships
            .Include(m => m.Club)
            .AsNoTracking()
            .Where(m => ids.Contains(m.UserId) && m.Status == ClubMembershipStatus.Approved && m.Club != null)
            .ToListAsync();

        return memberships
            .GroupBy(m => m.UserId)
            .ToDictionary(
                g => g.Key,
                g => g.OrderByDescending(m => m.Role)
                    .ThenBy(m => m.CreatedAtUtc)
                    .First().Club.Name);
    }

    private static decimal ComputePriceEur(decimal priceBgn)
        => Math.Round(priceBgn / BgnToEurRate, 0);

    private static ListingDto MapToListingDto(
        MarketplaceListing listing,
        Guid? currentUserId,
        string? sellerClubName)
    {
        return new ListingDto
        {
            Id = listing.Id,
            SellerId = listing.SellerId,
            SellerUsername = listing.Seller?.UserName ?? string.Empty,
            SellerFullName = listing.Seller?.FullName ?? string.Empty,
            SellerAvatarUrl = listing.Seller?.AvatarUrl,
            SellerClubName = sellerClubName,
            Title = listing.Title,
            Category = listing.Category,
            Condition = listing.Condition,
            PriceBgn = listing.PriceBgn,
            PriceEur = ComputePriceEur(listing.PriceBgn),
            Year = listing.Year,
            Size = listing.Size,
            Location = listing.Location,
            ImageUrls = listing.ImageUrls?.ToList() ?? new List<string>(),
            IsSold = listing.IsSold,
            IsSavedByCurrentUser = currentUserId.HasValue &&
                listing.SavedListings.Any(s => s.UserId == currentUserId.Value),
            InquiriesCount = listing.Inquiries.Count,
            CreatedAtUtc = listing.CreatedAtUtc
        };
    }

    private static ListingDetailDto MapToListingDetailDto(
        MarketplaceListing listing,
        Guid? currentUserId,
        string? sellerClubName,
        ApplicationUser? sellerOverride = null)
    {
        var seller = sellerOverride ?? listing.Seller;
        return new ListingDetailDto
        {
            Id = listing.Id,
            SellerId = listing.SellerId,
            SellerUsername = seller?.UserName ?? string.Empty,
            SellerFullName = seller?.FullName ?? string.Empty,
            SellerAvatarUrl = seller?.AvatarUrl,
            SellerClubName = sellerClubName,
            Title = listing.Title,
            Category = listing.Category,
            Condition = listing.Condition,
            PriceBgn = listing.PriceBgn,
            PriceEur = ComputePriceEur(listing.PriceBgn),
            Year = listing.Year,
            Size = listing.Size,
            Location = listing.Location,
            Description = listing.Description,
            ImageUrls = listing.ImageUrls?.ToList() ?? new List<string>(),
            IsSold = listing.IsSold,
            IsSavedByCurrentUser = currentUserId.HasValue &&
                listing.SavedListings.Any(s => s.UserId == currentUserId.Value),
            InquiriesCount = listing.Inquiries.Count,
            CreatedAtUtc = listing.CreatedAtUtc,
            UpdatedAtUtc = listing.UpdatedAtUtc
        };
    }
}
