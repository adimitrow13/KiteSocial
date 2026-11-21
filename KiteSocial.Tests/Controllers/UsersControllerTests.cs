using KiteSocial.API.Controllers;
using KiteSocial.API.DTOs.Auth;
using KiteSocial.API.DTOs.Users;
using KiteSocial.API.Services.Interfaces;
using KiteSocial.Tests.Common;
using Microsoft.AspNetCore.Mvc;
using Moq;
using Xunit;

namespace KiteSocial.Tests.Controllers;

public class UsersControllerTests
{
    [Fact]
    public async Task FollowUser_ShouldReturnBadRequest_WhenFollowingSelf()
    {
        var userId = Guid.NewGuid();
        var mockService = new Mock<IUserService>();
        mockService
            .Setup(s => s.FollowUserAsync(userId, userId))
            .ReturnsAsync(new FollowOperationResult(
                FollowOperationStatus.SelfFollowNotAllowed,
                ErrorMessage: "You cannot follow yourself."));

        var controller = new UsersController(mockService.Object);
        ControllerTestHelper.SetLoggedUser(controller, userId);

        var result = await controller.FollowUser(userId);

        Assert.IsType<BadRequestObjectResult>(result.Result);
    }

    [Fact]
    public async Task FollowUser_ShouldReturnOk_WhenValid()
    {
        var userId = Guid.NewGuid();
        var targetId = Guid.NewGuid();
        var mockService = new Mock<IUserService>();
        mockService
            .Setup(s => s.FollowUserAsync(userId, targetId))
            .ReturnsAsync(new FollowOperationResult(
                FollowOperationStatus.Success,
                new FollowResponseDto { IsFollowing = true, FollowersCount = 12 }));

        var controller = new UsersController(mockService.Object);
        ControllerTestHelper.SetLoggedUser(controller, userId);

        var result = await controller.FollowUser(targetId);

        var okResult = Assert.IsType<OkObjectResult>(result.Result);
        var body = Assert.IsType<FollowResponseDto>(okResult.Value);
        Assert.True(body.IsFollowing);
        Assert.Equal(12, body.FollowersCount);
    }

    [Fact]
    public async Task UpdateProfile_ShouldReturnOk_WhenValid()
    {
        var userId = Guid.NewGuid();
        var dto = new UpdateProfileDto { FullName = "Rider Pro", Bio = "Big air" };
        var mockService = new Mock<IUserService>();
        mockService
            .Setup(s => s.UpdateProfileAsync(userId, dto))
            .ReturnsAsync((new UserDto { Id = userId, FullName = "Rider Pro", Bio = "Big air" }, (string?)null));

        var controller = new UsersController(mockService.Object);
        ControllerTestHelper.SetLoggedUser(controller, userId);

        var result = await controller.UpdateProfile(dto);

        var okResult = Assert.IsType<OkObjectResult>(result.Result);
        var updated = Assert.IsType<UserDto>(okResult.Value);
        Assert.Equal("Rider Pro", updated.FullName);
    }

    [Fact]
    public async Task GetProfile_ShouldReturnNotFound_WhenMissing()
    {
        var id = Guid.NewGuid();
        var mockService = new Mock<IUserService>();
        mockService
            .Setup(s => s.GetPublicProfileAsync(id, null))
            .ReturnsAsync((PublicUserProfileDto?)null);

        var controller = new UsersController(mockService.Object);

        var result = await controller.GetProfile(id);

        Assert.IsType<NotFoundObjectResult>(result.Result);
    }
}
