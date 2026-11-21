using KiteSocial.API.DTOs.Clubs;
using KiteSocial.API.Models.Entities;
using KiteSocial.API.Services;
using KiteSocial.API.Services.Interfaces;
using KiteSocial.Tests.Common;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace KiteSocial.Tests.Services;

public class ClubServiceTests
{
    [Fact]
    public async Task CreateClubAsync_ShouldCreateClubWithCreatorAsApprovedAdmin_AndRejectDuplicateForSpot()
    {
        using var db = TestDbContextFactory.Create();
        var spot = new Spot { Id = Guid.NewGuid(), Name = "Gradina", Country = "Bulgaria" };
        var creatorId = Guid.NewGuid();
        db.Spots.Add(spot);
        db.Users.Add(new ApplicationUser { Id = creatorId, UserName = "founder", FullName = "Club Founder" });
        await db.SaveChangesAsync();

        var service = new ClubService(db);

        var (result, club, error) = await service.CreateClubAsync(new CreateSpotClubDto
        {
            SpotId = spot.Id,
            Name = "Gradina Kite Club",
            Description = "Official spot community",
            ContactInfo = "@gradinaclub",
            AccessMode = ClubAccessMode.Open
        }, creatorId);

        Assert.Equal(CreateClubResult.Success, result);
        Assert.Null(error);
        Assert.NotNull(club);
        Assert.True(club.Verified);
        Assert.StartsWith("PWR-", club.InviteCode);
        Assert.Equal(1, club.MembersCount);
        Assert.Equal(ClubMembershipStatus.Approved, club.CurrentUserMembershipStatus);
        Assert.Equal(ClubRole.Admin, club.CurrentUserRole);

        var membership = await db.ClubMemberships.SingleAsync(m => m.ClubId == club.Id && m.UserId == creatorId);
        Assert.Equal(ClubRole.Admin, membership.Role);
        Assert.Equal(ClubMembershipStatus.Approved, membership.Status);

        var duplicate = await service.CreateClubAsync(new CreateSpotClubDto
        {
            SpotId = spot.Id,
            Name = "Second Club"
        }, creatorId);
        Assert.Equal(CreateClubResult.ClubAlreadyExists, duplicate.Result);
    }

    [Fact]
    public async Task JoinClubAsync_ShouldApproveForOpen_AndSetPendingForApprovalRequired()
    {
        using var db = TestDbContextFactory.Create();
        var openSpot = new Spot { Id = Guid.NewGuid(), Name = "Open Spot", Country = "Bulgaria" };
        var privateSpot = new Spot { Id = Guid.NewGuid(), Name = "Private Spot", Country = "Greece" };
        var adminId = Guid.NewGuid();
        var riderId = Guid.NewGuid();

        db.Spots.AddRange(openSpot, privateSpot);
        db.Users.AddRange(
            new ApplicationUser { Id = adminId, UserName = "admin", FullName = "Admin" },
            new ApplicationUser { Id = riderId, UserName = "rider", FullName = "Rider" });
        await db.SaveChangesAsync();

        var service = new ClubService(db);
        var (_, openClub, _) = await service.CreateClubAsync(new CreateSpotClubDto
        {
            SpotId = openSpot.Id,
            Name = "Open Club",
            AccessMode = ClubAccessMode.Open
        }, adminId);

        var (_, privateClub, _) = await service.CreateClubAsync(new CreateSpotClubDto
        {
            SpotId = privateSpot.Id,
            Name = "Approval Club",
            AccessMode = ClubAccessMode.ApprovalRequired
        }, adminId);

        var openJoin = await service.JoinClubAsync(openClub!.Id, riderId);
        Assert.NotNull(openJoin);
        Assert.Equal(ClubMembershipStatus.Approved, openJoin.Status);
        Assert.Equal(ClubRole.Member, openJoin.Role);
        Assert.Equal(2, openJoin.MembersCount);

        var privateJoin = await service.JoinClubAsync(privateClub!.Id, riderId);
        Assert.NotNull(privateJoin);
        Assert.Equal(ClubMembershipStatus.Pending, privateJoin.Status);
        Assert.Equal(ClubRole.None, privateJoin.Role);
        Assert.Equal(1, privateJoin.MembersCount);
    }

    [Fact]
    public async Task ReviewJoinRequestAndAnnouncements_ShouldAllowAdminAndForbidNonAdmin()
    {
        using var db = TestDbContextFactory.Create();
        var spot = new Spot { Id = Guid.NewGuid(), Name = "Vromos", Country = "Bulgaria" };
        var adminId = Guid.NewGuid();
        var applicantId = Guid.NewGuid();
        var outsiderId = Guid.NewGuid();

        db.Spots.Add(spot);
        db.Users.AddRange(
            new ApplicationUser { Id = adminId, UserName = "admin", FullName = "Admin" },
            new ApplicationUser { Id = applicantId, UserName = "applicant", FullName = "Applicant", SkillLevel = SkillLevel.Advanced },
            new ApplicationUser { Id = outsiderId, UserName = "outsider", FullName = "Outsider" });
        await db.SaveChangesAsync();

        var service = new ClubService(db);
        var (_, club, _) = await service.CreateClubAsync(new CreateSpotClubDto
        {
            SpotId = spot.Id,
            Name = "Vromos Riders",
            AccessMode = ClubAccessMode.ApprovalRequired
        }, adminId);

        await service.JoinClubAsync(club!.Id, applicantId);

        // Non-admin cannot view pending requests, review, change mode, or post announcements
        var (nonAdminReqRes, _) = await service.GetPendingRequestsAsync(club.Id, outsiderId);
        var (nonAdminReviewRes, _) = await service.ReviewJoinRequestAsync(club.Id, applicantId, true, outsiderId);
        var (nonAdminModeRes, _) = await service.UpdateAccessModeAsync(club.Id, ClubAccessMode.Open, outsiderId);
        var (nonAdminAnnRes, _) = await service.CreateAnnouncementAsync(club.Id, new CreateClubAnnouncementDto { Content = "Hi" }, outsiderId);

        Assert.Equal(ClubActionResult.Forbidden, nonAdminReqRes);
        Assert.Equal(ClubActionResult.Forbidden, nonAdminReviewRes);
        Assert.Equal(ClubActionResult.Forbidden, nonAdminModeRes);
        Assert.Equal(ClubActionResult.Forbidden, nonAdminAnnRes);

        // Admin views pending requests and approves
        var (adminReqRes, requests) = await service.GetPendingRequestsAsync(club.Id, adminId);
        Assert.Equal(ClubActionResult.Success, adminReqRes);
        Assert.Single(requests!);

        var (approveRes, approvedReq) = await service.ReviewJoinRequestAsync(club.Id, applicantId, true, adminId);
        Assert.Equal(ClubActionResult.Success, approveRes);
        Assert.Equal(ClubMembershipStatus.Approved, approvedReq!.Status);

        // Approved regular member still cannot post announcements or reject others
        var (memberAnnRes, _) = await service.CreateAnnouncementAsync(club.Id, new CreateClubAnnouncementDto { Content = "Sneaky" }, applicantId);
        Assert.Equal(ClubActionResult.Forbidden, memberAnnRes);

        // Admin rejects another user
        await service.JoinClubAsync(club.Id, outsiderId);
        var (rejectRes, rejectedReq) = await service.ReviewJoinRequestAsync(club.Id, outsiderId, false, adminId);
        Assert.Equal(ClubActionResult.Success, rejectRes);
        Assert.Equal(ClubMembershipStatus.Rejected, rejectedReq!.Status);

        // Admin posts announcement
        var (annRes, ann) = await service.CreateAnnouncementAsync(club.Id, new CreateClubAnnouncementDto { Content = "25kt NE forecast Saturday!" }, adminId);
        Assert.Equal(ClubActionResult.Success, annRes);
        Assert.NotNull(ann);
        Assert.Equal("25kt NE forecast Saturday!", ann.Content);

        var announcements = await service.GetAnnouncementsAsync(club.Id);
        Assert.Single(announcements!);

        // GetMyClubs returns approved/pending clubs, excludes rejected
        var applicantClubs = await service.GetMyClubsAsync(applicantId);
        var outsiderClubs = await service.GetMyClubsAsync(outsiderId);
        Assert.Single(applicantClubs);
        Assert.Empty(outsiderClubs);
    }
}
