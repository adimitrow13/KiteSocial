using KiteSocial.API.DTOs.Chat;
using KiteSocial.API.Models.Entities;
using KiteSocial.API.Services;
using KiteSocial.API.Services.Interfaces;
using KiteSocial.Tests.Common;
using Xunit;

namespace KiteSocial.Tests.Services;

public class ChatServiceTests
{
    [Fact]
    public async Task CountryChat_ShouldSendAndReturnMessagesChronologically()
    {
        using var db = TestDbContextFactory.Create();
        var userId = Guid.NewGuid();
        db.Users.Add(new ApplicationUser { Id = userId, UserName = "ivan", FullName = "Ivan Kite" });
        await db.SaveChangesAsync();

        var service = new ChatService(db);

        var m1 = await service.SendCountryMessageAsync("България", new SendChatMessageDto { Content = "First!" }, userId);
        await Task.Delay(5);
        var m2 = await service.SendCountryMessageAsync("България", new SendChatMessageDto { Content = "Wind is 22 knots at Gradina" }, userId);
        await service.SendCountryMessageAsync("Гърция", new SendChatMessageDto { Content = "Meltemi in Paros" }, userId);

        var bgMessages = (await service.GetCountryMessagesAsync("България", 50)).ToList();
        Assert.Equal(2, bgMessages.Count);
        Assert.Equal(m1.Id, bgMessages[0].Id);
        Assert.Equal(m2.Id, bgMessages[1].Id);
        Assert.Equal("ivan", bgMessages[0].UserName);
    }

    [Fact]
    public async Task ClubChat_ShouldBlockNonMembersAndPendingUsers_AndAllowApprovedMembers()
    {
        using var db = TestDbContextFactory.Create();
        var spot = new Spot { Id = Guid.NewGuid(), Name = "Shkorpilovtsi", Country = "Bulgaria" };
        var adminId = Guid.NewGuid();
        var approvedId = Guid.NewGuid();
        var pendingId = Guid.NewGuid();
        var outsiderId = Guid.NewGuid();

        db.Spots.Add(spot);
        db.Users.AddRange(
            new ApplicationUser { Id = adminId, UserName = "admin", FullName = "Admin" },
            new ApplicationUser { Id = approvedId, UserName = "member", FullName = "Member" },
            new ApplicationUser { Id = pendingId, UserName = "pending", FullName = "Pending" },
            new ApplicationUser { Id = outsiderId, UserName = "outsider", FullName = "Outsider" });

        var club = new SpotClub
        {
            SpotId = spot.Id,
            Name = "Shkorpilovtsi Club",
            InviteCode = "PWR-TEST01",
            AccessMode = ClubAccessMode.ApprovalRequired,
            CreatedById = adminId
        };
        db.SpotClubs.Add(club);
        db.ClubMemberships.AddRange(
            new ClubMembership { ClubId = club.Id, UserId = adminId, Role = ClubRole.Admin, Status = ClubMembershipStatus.Approved },
            new ClubMembership { ClubId = club.Id, UserId = approvedId, Role = ClubRole.Member, Status = ClubMembershipStatus.Approved },
            new ClubMembership { ClubId = club.Id, UserId = pendingId, Role = ClubRole.Member, Status = ClubMembershipStatus.Pending });
        await db.SaveChangesAsync();

        var service = new ChatService(db);

        // Non-member blocked
        Assert.False(await service.IsApprovedClubMemberAsync(club.Id, outsiderId));
        var (outsiderGetRes, _) = await service.GetClubMessagesAsync(club.Id, outsiderId);
        var (outsiderSendRes, _) = await service.SendClubMessageAsync(club.Id, new SendChatMessageDto { Content = "Hi" }, outsiderId);
        Assert.Equal(ChatActionResult.Forbidden, outsiderGetRes);
        Assert.Equal(ChatActionResult.Forbidden, outsiderSendRes);

        // Pending member blocked
        Assert.False(await service.IsApprovedClubMemberAsync(club.Id, pendingId));
        var (pendingGetRes, _) = await service.GetClubMessagesAsync(club.Id, pendingId);
        var (pendingSendRes, _) = await service.SendClubMessageAsync(club.Id, new SendChatMessageDto { Content = "Let me in" }, pendingId);
        Assert.Equal(ChatActionResult.Forbidden, pendingGetRes);
        Assert.Equal(ChatActionResult.Forbidden, pendingSendRes);

        // Approved member allowed
        Assert.True(await service.IsApprovedClubMemberAsync(club.Id, approvedId));
        var (sendRes, sentMsg) = await service.SendClubMessageAsync(club.Id, new SendChatMessageDto { Content = "See you on the beach!" }, approvedId);
        Assert.Equal(ChatActionResult.Success, sendRes);
        Assert.NotNull(sentMsg);
        Assert.Equal(club.Id, sentMsg.ClubId);

        var (getRes, clubMsgs) = await service.GetClubMessagesAsync(club.Id, adminId);
        Assert.Equal(ChatActionResult.Success, getRes);
        Assert.Single(clubMsgs!);
        Assert.Equal("See you on the beach!", clubMsgs!.First().Content);

        // Non-existent club returns ClubNotFound
        var (missingRes, _) = await service.GetClubMessagesAsync(Guid.NewGuid(), adminId);
        Assert.Equal(ChatActionResult.ClubNotFound, missingRes);
    }
}
