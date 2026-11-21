using KiteSocial.API.Controllers;
using KiteSocial.API.DTOs.Notifications;
using KiteSocial.API.Services.Interfaces;
using KiteSocial.Tests.Common;
using Microsoft.AspNetCore.Mvc;
using Moq;
using Xunit;

namespace KiteSocial.Tests.Controllers;

public class NotificationsControllerTests
{
    [Fact]
    public async Task RegisterDeviceTokenAndMarkAllAsRead_ShouldReturnOk()
    {
        var userId = Guid.NewGuid();
        var dto = new RegisterDeviceTokenDto { Token = "dev-tok", Platform = "ios" };
        var mockService = new Mock<INotificationService>();
        mockService
            .Setup(s => s.UpsertDeviceTokenAsync(userId, dto))
            .ReturnsAsync(new DeviceTokenResponseDto { Id = Guid.NewGuid(), Token = "dev-tok", Platform = "ios" });
        mockService
            .Setup(s => s.MarkAllAsReadAsync(userId))
            .ReturnsAsync(new ReadAllNotificationsResponseDto { MarkedAsReadCount = 3 });

        var controller = new NotificationsController(mockService.Object);
        ControllerTestHelper.SetLoggedUser(controller, userId);

        var tokenRes = await controller.RegisterDeviceToken(dto);
        var tokenOk = Assert.IsType<OkObjectResult>(tokenRes.Result);
        var tokenBody = Assert.IsType<DeviceTokenResponseDto>(tokenOk.Value);
        Assert.Equal("ios", tokenBody.Platform);

        var readRes = await controller.MarkAllAsRead();
        var readOk = Assert.IsType<OkObjectResult>(readRes.Result);
        var readBody = Assert.IsType<ReadAllNotificationsResponseDto>(readOk.Value);
        Assert.Equal(3, readBody.MarkedAsReadCount);
    }

    [Fact]
    public async Task UpsertWindAlert_ShouldReturnNotFound_WhenSpotMissing()
    {
        var userId = Guid.NewGuid();
        var spotId = Guid.NewGuid();
        var dto = new UpsertWindAlertDto { MinWindKnots = 20, Enabled = true };
        var mockService = new Mock<INotificationService>();
        mockService
            .Setup(s => s.UpsertWindAlertAsync(userId, spotId, dto))
            .ReturnsAsync((SpotAlertSubscriptionDto?)null);

        var controller = new NotificationsController(mockService.Object);
        ControllerTestHelper.SetLoggedUser(controller, userId);

        var res = await controller.UpsertWindAlert(spotId, dto);

        Assert.IsType<NotFoundObjectResult>(res.Result);
    }
}
