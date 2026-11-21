using KiteSocial.API.Controllers;
using KiteSocial.API.DTOs.Auth;
using KiteSocial.API.Services.Interfaces;
using KiteSocial.Tests.Common;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Moq;
using Xunit;

namespace KiteSocial.Tests.Controllers;

public class AuthControllerTests
{
    [Fact]
    public async Task Login_ShouldReturn423Locked_WhenAccountIsLockedOut()
    {
        var mockService = new Mock<IAuthService>();
        var dto = new LoginDto { UsernameOrEmail = "locked", Password = "bad" };
        mockService
            .Setup(s => s.LoginAsync(dto))
            .ReturnsAsync(new AuthOperationResult<AuthResponseDto>(
                AuthOperationStatus.LockedOut,
                Message: "Account is locked."));

        var controller = new AuthController(mockService.Object);

        var result = await controller.Login(dto);

        var statusResult = Assert.IsType<ObjectResult>(result.Result);
        Assert.Equal(StatusCodes.Status423Locked, statusResult.StatusCode);
    }

    [Fact]
    public async Task ExternalGoogle_ShouldReturn501ProblemDetails_WhenNotConfigured()
    {
        var mockService = new Mock<IAuthService>();
        var dto = new ExternalLoginDto { IdToken = "google-token" };
        mockService
            .Setup(s => s.ExternalLoginAsync("google", dto))
            .ReturnsAsync(new AuthOperationResult<AuthResponseDto>(
                AuthOperationStatus.NotConfigured,
                Message: "Set GOOGLE_CLIENT_ID / APPLE_CLIENT_ID to enable."));

        var controller = new AuthController(mockService.Object);

        var result = await controller.ExternalGoogle(dto);

        var statusResult = Assert.IsType<ObjectResult>(result.Result);
        Assert.Equal(StatusCodes.Status501NotImplemented, statusResult.StatusCode);
        var problem = Assert.IsType<ProblemDetails>(statusResult.Value);
        Assert.Equal(StatusCodes.Status501NotImplemented, problem.Status);
        Assert.Equal("External login is not configured", problem.Title);
    }

    [Fact]
    public async Task Refresh_ShouldReturnUnauthorized_WhenReuseDetected()
    {
        var mockService = new Mock<IAuthService>();
        var dto = new RefreshTokenDto { RefreshToken = "reused-token" };
        mockService
            .Setup(s => s.RefreshAsync(dto))
            .ReturnsAsync(new AuthOperationResult<AuthResponseDto>(
                AuthOperationStatus.Unauthorized,
                Message: "Refresh token reuse detected."));

        var controller = new AuthController(mockService.Object);

        var result = await controller.Refresh(dto);

        Assert.IsType<UnauthorizedObjectResult>(result.Result);
    }

    [Fact]
    public async Task GetCurrentUser_ShouldReturnOk_WhenAuthenticatedAndFound()
    {
        var userId = Guid.NewGuid();
        var mockService = new Mock<IAuthService>();
        mockService
            .Setup(s => s.GetCurrentUserAsync(userId))
            .ReturnsAsync(new AuthOperationResult<UserDto>(
                AuthOperationStatus.Success,
                new UserDto { Id = userId, Username = "kiter" }));

        var controller = new AuthController(mockService.Object);
        ControllerTestHelper.SetLoggedUser(controller, userId);

        var result = await controller.GetCurrentUser();

        var okResult = Assert.IsType<OkObjectResult>(result.Result);
        var user = Assert.IsType<UserDto>(okResult.Value);
        Assert.Equal(userId, user.Id);
    }
}
