using KiteSocial.API.DTOs.Marketplace;
using KiteSocial.API.Models.Entities;
using KiteSocial.API.Services;
using KiteSocial.API.Services.Interfaces;
using KiteSocial.Tests.Common;
using Xunit;

namespace KiteSocial.Tests.Services;

public class ListingServiceTests
{
    [Fact]
    public async Task CreateAndFilterListings_ShouldFilterByCategoryConditionSearchAndOnlySaved()
    {
        using var db = TestDbContextFactory.Create();
        var sellerId = Guid.NewGuid();
        var buyerId = Guid.NewGuid();
        var spot = new Spot { Id = Guid.NewGuid(), Name = "Gradina", Country = "Bulgaria" };
        db.Spots.Add(spot);
        db.Users.AddRange(
            new ApplicationUser { Id = sellerId, UserName = "seller", FullName = "Seller Name" },
            new ApplicationUser { Id = buyerId, UserName = "buyer", FullName = "Buyer Name" });

        var club = new SpotClub
        {
            SpotId = spot.Id,
            Name = "Gradina Club",
            InviteCode = "PWR-CLUB1",
            CreatedById = sellerId
        };
        db.SpotClubs.Add(club);
        db.ClubMemberships.Add(new ClubMembership
        {
            ClubId = club.Id,
            UserId = sellerId,
            Role = ClubRole.Admin,
            Status = ClubMembershipStatus.Approved
        });
        await db.SaveChangesAsync();

        var service = new ListingService(db);

        var kite = await service.CreateListingAsync(new CreateListingDto
        {
            Title = "Duotone Evo SLS 9m",
            Category = "Крила",
            Condition = "Като ново",
            PriceBgn = 1955.83m,
            Year = 2024,
            Size = "9m",
            Location = "Бургас",
            Description = "Flown 5 times, crisp canopy",
            ImageUrls = new List<string> { "https://cdn.example.com/evo.jpg" }
        }, sellerId);

        var board = await service.CreateListingAsync(new CreateListingDto
        {
            Title = "Jaime SLS 136x41",
            Category = "Бордове",
            Condition = "Ново",
            PriceBgn = 1400m,
            Year = 2025,
            Size = "136",
            Location = "Варна",
            Description = "Brand new twin tip"
        }, sellerId);

        Assert.Equal(1000m, kite.PriceEur);
        Assert.Equal("Gradina Club", kite.SellerClubName);

        // Save kite as buyer
        var saveRes = await service.ToggleSaveAsync(kite.Id, buyerId);
        Assert.NotNull(saveRes);
        Assert.True(saveRes.IsSaved);

        var byCat = (await service.GetListingsAsync("Крила", null, null, false, buyerId)).ToList();
        Assert.Single(byCat);
        Assert.Equal(kite.Id, byCat[0].Id);
        Assert.True(byCat[0].IsSavedByCurrentUser);

        var byConditionNew = (await service.GetListingsAsync(null, "Ново", null, false, buyerId)).ToList();
        Assert.Single(byConditionNew);
        Assert.Equal(board.Id, byConditionNew[0].Id);

        var byConditionUsed = (await service.GetListingsAsync(null, "Употребявано", null, false, buyerId)).ToList();
        Assert.Single(byConditionUsed);
        Assert.Equal(kite.Id, byConditionUsed[0].Id);

        var bySearch = (await service.GetListingsAsync(null, null, "Варна", false, buyerId)).ToList();
        Assert.Single(bySearch);
        Assert.Equal(board.Id, bySearch[0].Id);

        var onlySaved = (await service.GetListingsAsync(null, null, null, true, buyerId)).ToList();
        Assert.Single(onlySaved);
        Assert.Equal(kite.Id, onlySaved[0].Id);

        // Unsave
        var unsaveRes = await service.ToggleSaveAsync(kite.Id, buyerId);
        Assert.NotNull(unsaveRes);
        Assert.False(unsaveRes.IsSaved);
        Assert.Empty(await service.GetListingsAsync(null, null, null, true, buyerId));
    }

    [Fact]
    public async Task ToggleSoldAndDeleteListing_ShouldEnforceOwnerPermissions()
    {
        using var db = TestDbContextFactory.Create();
        var ownerId = Guid.NewGuid();
        var strangerId = Guid.NewGuid();
        db.Users.AddRange(
            new ApplicationUser { Id = ownerId, UserName = "owner", FullName = "Owner" },
            new ApplicationUser { Id = strangerId, UserName = "stranger", FullName = "Stranger" });
        await db.SaveChangesAsync();

        var service = new ListingService(db);
        var listing = await service.CreateListingAsync(new CreateListingDto
        {
            Title = "Click Bar 2024",
            Category = "Барове",
            Condition = "Добро",
            PriceBgn = 600m,
            Location = "София",
            Description = "Clean lines"
        }, ownerId);

        // Stranger cannot mark sold or delete
        var (strangerSoldRes, _) = await service.ToggleSoldAsync(listing.Id, strangerId, true);
        var strangerDeleteRes = await service.DeleteListingAsync(listing.Id, strangerId);
        Assert.Equal(ListingActionResult.Forbidden, strangerSoldRes);
        Assert.Equal(ListingActionResult.Forbidden, strangerDeleteRes);

        // Owner marks sold
        var (ownerSoldRes, updated) = await service.ToggleSoldAsync(listing.Id, ownerId, true);
        Assert.Equal(ListingActionResult.Success, ownerSoldRes);
        Assert.True(updated!.IsSold);

        // Owner deletes listing (with saved bookmark + inquiry present)
        await service.ToggleSaveAsync(listing.Id, strangerId);
        await service.CreateInquiryAsync(listing.Id, new CreateInquiryDto { Message = "Still available?" }, strangerId);

        var ownerDeleteRes = await service.DeleteListingAsync(listing.Id, ownerId);
        Assert.Equal(ListingActionResult.Success, ownerDeleteRes);
        Assert.Null(await service.GetListingByIdAsync(listing.Id, ownerId));
    }

    [Fact]
    public async Task Inquiries_ShouldPersistAndRestrictListingInquiriesToSeller()
    {
        using var db = TestDbContextFactory.Create();
        var sellerId = Guid.NewGuid();
        var buyerId = Guid.NewGuid();
        db.Users.AddRange(
            new ApplicationUser { Id = sellerId, UserName = "seller", FullName = "Seller" },
            new ApplicationUser { Id = buyerId, UserName = "buyer", FullName = "Buyer" });
        await db.SaveChangesAsync();

        var service = new ListingService(db);
        var listing = await service.CreateListingAsync(new CreateListingDto
        {
            Title = "Ion Apex Harness",
            Category = "Трапци",
            Condition = "Добро",
            PriceBgn = 350m,
            Size = "M",
            Location = "Бургас",
            Description = "Great condition"
        }, sellerId);

        Assert.Null(await service.CreateInquiryAsync(Guid.NewGuid(), new CreateInquiryDto { Message = "Hi" }, buyerId));

        var inquiry = await service.CreateInquiryAsync(listing.Id, new CreateInquiryDto
        {
            Message = "Can I inspect it at Gradina this weekend?"
        }, buyerId);

        Assert.NotNull(inquiry);
        Assert.Equal("buyer", inquiry.SenderUsername);
        Assert.Equal("Can I inspect it at Gradina this weekend?", inquiry.Message);

        var (buyerGetRes, _) = await service.GetInquiriesAsync(listing.Id, buyerId);
        Assert.Equal(ListingActionResult.Forbidden, buyerGetRes);

        var (sellerGetRes, inquiries) = await service.GetInquiriesAsync(listing.Id, sellerId);
        Assert.Equal(ListingActionResult.Success, sellerGetRes);
        Assert.Single(inquiries!);
    }
}
