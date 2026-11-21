using System.Security.Claims;
using KiteSocial.API.DTOs.Chat;
using KiteSocial.API.Hubs;
using KiteSocial.API.Models.Entities;
using KiteSocial.API.Services.Interfaces;
using Microsoft.AspNetCore.SignalR;
using Moq;
using Xunit;

namespace KiteSocial.Tests.Hubs;

public class ChatHubTests
{
    private static ChatHub CreateHub(
        IChatService chatService,
        Guid userId,
        out Mock<IGroupManager> groupsMock,
        out Mock<IClientProxy> groupClientMock)
    {
        groupsMock = new Mock<IGroupManager>();
        groupClientMock = new Mock<IClientProxy>();

        var clientsMock = new Mock<IHubCallerClients>();
        clientsMock.Setup(c => c.Group(It.IsAny<string>())).Returns(groupClientMock.Object);

        var contextMock = new Mock<HubCallerContext>();
        var principal = new ClaimsPrincipal(new ClaimsIdentity(new[]
        {
            new Claim(ClaimTypes.NameIdentifier, userId.ToString())
        }, "TestJwt"));
        contextMock.Setup(c => c.User).Returns(principal);
        contextMock.Setup(c => c.ConnectionId).Returns("conn-1");

        return new ChatHub(chatService)
        {
            Groups = groupsMock.Object,
            Clients = clientsMock.Object,
            Context = contextMock.Object
        };
    }

    [Fact]
    public async Task JoinClubChannel_ShouldThrowHubException_WhenUserNotApprovedMember()
    {
        var clubId = Guid.NewGuid();
        var userId = Guid.NewGuid();
        var chatServiceMock = new Mock<IChatService>();
        chatServiceMock.Setup(s => s.IsApprovedClubMemberAsync(clubId, userId)).ReturnsAsync(false);

        var hub = CreateHub(chatServiceMock.Object, userId, out var groupsMock, out _);

        var ex = await Assert.ThrowsAsync<HubException>(() => hub.JoinClubChannel(clubId));
        Assert.Contains("Forbidden", ex.Message);
        groupsMock.Verify(g => g.AddToGroupAsync(It.IsAny<string>(), It.IsAny<string>(), default), Times.Never);
    }

    [Fact]
    public async Task JoinAndSendClubMessage_ShouldAddToGroupAndBroadcast_WhenApprovedMember()
    {
        var clubId = Guid.NewGuid();
        var userId = Guid.NewGuid();
        var chatServiceMock = new Mock<IChatService>();
        chatServiceMock.Setup(s => s.IsApprovedClubMemberAsync(clubId, userId)).ReturnsAsync(true);
        chatServiceMock
            .Setup(s => s.SendClubMessageAsync(clubId, It.IsAny<SendChatMessageDto>(), userId))
            .ReturnsAsync((ChatActionResult.Success, new ChatMessageDto
            {
                Id = Guid.NewGuid(),
                ChannelType = ChatChannelType.Club,
                ClubId = clubId,
                UserId = userId,
                Content = "Session at 4pm!"
            }));

        var hub = CreateHub(chatServiceMock.Object, userId, out var groupsMock, out var groupClientMock);

        await hub.JoinClubChannel(clubId);
        groupsMock.Verify(g => g.AddToGroupAsync("conn-1", $"club:{clubId}", default), Times.Once);

        await hub.SendClubMessage(clubId, "Session at 4pm!");
        groupClientMock.Verify(
            c => c.SendCoreAsync(
                "ReceiveMessage",
                It.Is<object?[]>(args => args.Length == 1 && ((ChatMessageDto)args[0]!).Content == "Session at 4pm!"),
                default),
            Times.Once);
    }
}
