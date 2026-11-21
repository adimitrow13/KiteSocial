using KiteSocial.API.Controllers;
using KiteSocial.API.DTOs.Marketplace;
using KiteSocial.API.Services.Interfaces;
using KiteSocial.Tests.Common;
using Microsoft.AspNetCore.Mvc;
using Moq;
using Xunit;

namespace KiteSocial.Tests.Controllers;

public class ListingsControllerTests
{
    [Fact]
    public async Task ToggleSoldAndDelete_ShouldReturnForbid_WhenNonOwner()
    {
        var listingId = Guid.NewGuid();
        var nonOwnerId = Guid.NewGuid();
        var mockService = new Mock<IListingService>();

        mockService
            .Setup(s => s.ToggleSoldAsync(listingId, nonOwnerId, null))
            .ReturnsAsync((ListingActionResult.Forbidden, (ListingDetailDto?)null));
        mockService
            .Setup(s => s.DeleteListingAsync(listingId, nonOwnerId))
            .ReturnsAsync(ListingActionResult.Forbidden);

        var controller = new ListingsController(mockService.Object);
        ControllerTestHelper.SetLoggedUser(controller, nonOwnerId);

        var soldRes = await controller.ToggleSold(listingId);
        var deleteRes = await controller.DeleteListing(listingId);

        Assert.IsType<ForbidResult>(soldRes.Result);
        Assert.IsType<ForbidResult>(deleteRes);
    }

    [Fact]
    public async Task DeleteListing_ShouldReturnNoContent_WhenOwner()
    {
        var listingId = Guid.NewGuid();
        var ownerId = Guid.NewGuid();
        var mockService = new Mock<IListingService>();
        mockService
            .Setup(s => s.DeleteListingAsync(listingId, ownerId))
            .ReturnsAsync(ListingActionResult.Success);

        var controller = new ListingsController(mockService.Object);
        ControllerTestHelper.SetLoggedUser(controller, ownerId);

        var res = await controller.DeleteListing(listingId);

        Assert.IsType<NoContentResult>(res);
    }

    [Fact]
    public async Task CreateInquiry_ShouldReturnCreated_WhenValid()
    {
        var listingId = Guid.NewGuid();
        var buyerId = Guid.NewGuid();
        var dto = new CreateInquiryDto { Message = "Interested in the kite" };
        var inquiry = new InquiryDto { Id = Guid.NewGuid(), ListingId = listingId, SenderId = buyerId, Message = dto.Message };

        var mockService = new Mock<IListingService>();
        mockService
            .Setup(s => s.CreateInquiryAsync(listingId, dto, buyerId))
            .ReturnsAsync(inquiry);

        var controller = new ListingsController(mockService.Object);
        ControllerTestHelper.SetLoggedUser(controller, buyerId);

        var res = await controller.CreateInquiry(listingId, dto);

        var created = Assert.IsType<CreatedAtActionResult>(res.Result);
        var body = Assert.IsType<InquiryDto>(created.Value);
        Assert.Equal("Interested in the kite", body.Message);
    }
}
