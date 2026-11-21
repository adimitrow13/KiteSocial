using KiteSocial.API.Controllers;
using KiteSocial.API.DTOs.Chat;
using KiteSocial.API.Models.Entities;
using KiteSocial.API.Services.Interfaces;
using KiteSocial.Tests.Common;
using Microsoft.AspNetCore.Mvc;
using Moq;
using Xunit;

namespace KiteSocial.Tests.Controllers;

public class ChatsControllerTests
{
    [Fact]
    public async Task GetAndSendClubMessages_ShouldReturnForbid_WhenNotApprovedMember()
    {
        var clubId = Guid.NewGuid();
        var userId = Guid.NewGuid();
        var dto = new SendChatMessageDto { Content = "Hello club" };
        var mockService = new Mock<IChatService>();

        mockService
            .Setup(s => s.GetClubMessagesAsync(clubId, userId, 50))
            .ReturnsAsync((ChatActionResult.Forbidden, (IEnumerable<ChatMessageDto>?)null));
        mockService
            .Setup(s => s.SendClubMessageAsync(clubId, dto, userId))
            .ReturnsAsync((ChatActionResult.Forbidden, (ChatMessageDto?)null));

        var controller = new ChatsController(mockService.Object);
        ControllerTestHelper.SetLoggedUser(controller, userId);

        var getRes = await controller.GetClubMessages(clubId);
        var sendRes = await controller.SendClubMessage(clubId, dto);

        Assert.IsType<ForbidResult>(getRes.Result);
        Assert.IsType<ForbidResult>(sendRes.Result);
    }

    [Fact]
    public async Task SendCountryMessage_ShouldReturnCreatedAtAction_WhenValid()
    {
        var userId = Guid.NewGuid();
        var dto = new SendChatMessageDto { Content = "Wind is pumping!" };
        var msgDto = new ChatMessageDto
        {
            Id = Guid.NewGuid(),
            ChannelType = ChatChannelType.Country,
            ChannelKey = "България",
            UserId = userId,
            Content = dto.Content
        };

        var mockService = new Mock<IChatService>();
        mockService
            .Setup(s => s.SendCountryMessageAsync("България", dto, userId))
            .ReturnsAsync(msgDto);

        var controller = new ChatsController(mockService.Object);
        ControllerTestHelper.SetLoggedUser(controller, userId);

        var result = await controller.SendCountryMessage("България", dto);

        var created = Assert.IsType<CreatedAtActionResult>(result.Result);
        var body = Assert.IsType<ChatMessageDto>(created.Value);
        Assert.Equal("Wind is pumping!", body.Content);
    }
}
