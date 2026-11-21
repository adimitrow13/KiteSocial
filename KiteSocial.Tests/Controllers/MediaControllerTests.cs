using KiteSocial.API.Controllers;
using KiteSocial.API.DTOs.Media;
using KiteSocial.API.Services.Interfaces;
using KiteSocial.Tests.Common;
using Microsoft.AspNetCore.Mvc;
using Moq;
using Xunit;

namespace KiteSocial.Tests.Controllers;

public class MediaControllerTests
{
    [Fact]
    public async Task PresignUpload_ShouldReturnOk_WhenValid_AndBadRequest_WhenInvalid()
    {
        var userId = Guid.NewGuid();
        var validDto = new PresignMediaRequestDto
        {
            FileName = "kite.jpg",
            ContentType = "image/jpeg",
            SizeBytes = 2048
        };
        var invalidDto = new PresignMediaRequestDto
        {
            FileName = "doc.pdf",
            ContentType = "application/pdf",
            SizeBytes = 2048
        };

        var mockService = new Mock<IMediaService>();
        mockService
            .Setup(s => s.CreatePresignedUploadAsync(validDto, userId))
            .ReturnsAsync((new PresignMediaResponseDto
            {
                UploadUrl = "https://upload.example.com/put",
                PublicUrl = "https://cdn.example.com/kite.jpg",
                ExpiresAtUtc = DateTime.UtcNow.AddMinutes(15)
            }, (string?)null));
        mockService
            .Setup(s => s.CreatePresignedUploadAsync(invalidDto, userId))
            .ReturnsAsync(((PresignMediaResponseDto?)null, "Unsupported content type."));

        var controller = new MediaController(mockService.Object);
        ControllerTestHelper.SetLoggedUser(controller, userId);

        var ok = await controller.PresignUpload(validDto);
        var okResult = Assert.IsType<OkObjectResult>(ok.Result);
        var body = Assert.IsType<PresignMediaResponseDto>(okResult.Value);
        Assert.Equal("https://cdn.example.com/kite.jpg", body.PublicUrl);

        var bad = await controller.PresignUpload(invalidDto);
        Assert.IsType<BadRequestObjectResult>(bad.Result);
    }
}
