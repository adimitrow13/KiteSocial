using KiteSocial.API.Controllers;
using KiteSocial.API.DTOs.Clubs;
using KiteSocial.API.Models.Entities;
using KiteSocial.API.Services.Interfaces;
using KiteSocial.Tests.Common;
using Microsoft.AspNetCore.Mvc;
using Moq;
using Xunit;

namespace KiteSocial.Tests.Controllers;

public class ClubsControllerTests
{
    [Fact]
    public async Task CreateClub_ShouldReturnCreatedAtAction_AndConflictWhenDuplicate()
    {
        var userId = Guid.NewGuid();
        var spotId = Guid.NewGuid();
        var dto = new CreateSpotClubDto { SpotId = spotId, Name = "Gradina Club" };
        var clubDto = new SpotClubDto { Id = Guid.NewGuid(), SpotId = spotId, Name = "Gradina Club" };

        var mockService = new Mock<IClubService>();
        mockService
            .SetupSequence(s => s.CreateClubAsync(dto, userId))
            .ReturnsAsync((CreateClubResult.Success, clubDto, (string?)null))
            .ReturnsAsync((CreateClubResult.ClubAlreadyExists, (SpotClubDto?)null, "Already exists"));

        var controller = new ClubsController(mockService.Object);
        ControllerTestHelper.SetLoggedUser(controller, userId);

        var created = await controller.CreateClub(dto);
        var createdResult = Assert.IsType<CreatedAtActionResult>(created.Result);
        Assert.Equal(nameof(ClubsController.GetClubBySpot), createdResult.ActionName);

        var conflict = await controller.CreateClub(dto);
        Assert.IsType<ConflictObjectResult>(conflict.Result);
    }

    [Fact]
    public async Task AdminEndpoints_ShouldReturnForbid_WhenNonAdmin()
    {
        var clubId = Guid.NewGuid();
        var targetUserId = Guid.NewGuid();
        var nonAdminId = Guid.NewGuid();
        var mockService = new Mock<IClubService>();

        mockService
            .Setup(s => s.GetPendingRequestsAsync(clubId, nonAdminId))
            .ReturnsAsync((ClubActionResult.Forbidden, (IEnumerable<ClubMemberRequestDto>?)null));
        mockService
            .Setup(s => s.ReviewJoinRequestAsync(clubId, targetUserId, true, nonAdminId))
            .ReturnsAsync((ClubActionResult.Forbidden, (ClubMemberRequestDto?)null));
        mockService
            .Setup(s => s.CreateAnnouncementAsync(clubId, It.IsAny<CreateClubAnnouncementDto>(), nonAdminId))
            .ReturnsAsync((ClubActionResult.Forbidden, (ClubAnnouncementDto?)null));

        var controller = new ClubsController(mockService.Object);
        ControllerTestHelper.SetLoggedUser(controller, nonAdminId);

        var reqResult = await controller.GetPendingRequests(clubId);
        var reviewResult = await controller.ReviewJoinRequest(clubId, targetUserId, new ReviewClubRequestDto { Approve = true });
        var annResult = await controller.CreateAnnouncement(clubId, new CreateClubAnnouncementDto { Content = "Test" });

        Assert.IsType<ForbidResult>(reqResult.Result);
        Assert.IsType<ForbidResult>(reviewResult.Result);
        Assert.IsType<ForbidResult>(annResult.Result);
    }

    [Fact]
    public async Task JoinClub_ShouldReturnOk_WithMembershipStatus()
    {
        var clubId = Guid.NewGuid();
        var userId = Guid.NewGuid();
        var mockService = new Mock<IClubService>();
        mockService
            .Setup(s => s.JoinClubAsync(clubId, userId))
            .ReturnsAsync(new ClubJoinResponseDto
            {
                ClubId = clubId,
                Status = ClubMembershipStatus.Pending,
                Role = ClubRole.None,
                MembersCount = 3
            });

        var controller = new ClubsController(mockService.Object);
        ControllerTestHelper.SetLoggedUser(controller, userId);

        var result = await controller.JoinClub(clubId);

        var okResult = Assert.IsType<OkObjectResult>(result.Result);
        var dto = Assert.IsType<ClubJoinResponseDto>(okResult.Value);
        Assert.Equal(ClubMembershipStatus.Pending, dto.Status);
    }
}
