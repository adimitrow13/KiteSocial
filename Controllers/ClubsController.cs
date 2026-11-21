using System.Security.Claims;
using KiteSocial.API.DTOs.Clubs;
using KiteSocial.API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace KiteSocial.API.Controllers;

[ApiController]
[Route("api/[controller]")]
public class ClubsController : ControllerBase
{
    private readonly IClubService _clubService;

    public ClubsController(IClubService clubService)
    {
        _clubService = clubService;
    }

    [HttpGet("by-spot/{spotId:guid}")]
    public async Task<ActionResult<SpotClubDto>> GetClubBySpot(Guid spotId)
    {
        var currentUserId = GetCurrentUserId();
        var club = await _clubService.GetClubBySpotAsync(spotId, currentUserId);
        if (club == null)
        {
            return NotFound(new { Message = "No official club registered for this spot." });
        }

        return Ok(club);
    }

    [Authorize]
    [HttpGet("my")]
    public async Task<ActionResult<IEnumerable<SpotClubDto>>> GetMyClubs()
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        var clubs = await _clubService.GetMyClubsAsync(userId.Value);
        return Ok(clubs);
    }

    [Authorize]
    [HttpPost]
    public async Task<ActionResult<SpotClubDto>> CreateClub([FromBody] CreateSpotClubDto dto)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        var (result, club, errorMessage) = await _clubService.CreateClubAsync(dto, userId.Value);
        return result switch
        {
            CreateClubResult.SpotNotFound => NotFound(new { Message = errorMessage ?? "Spot not found." }),
            CreateClubResult.ClubAlreadyExists => Conflict(new { Message = errorMessage ?? "A club already exists for this spot." }),
            CreateClubResult.Success => CreatedAtAction(nameof(GetClubBySpot), new { spotId = club!.SpotId }, club),
            _ => BadRequest(new { Message = errorMessage ?? "Unable to create club." })
        };
    }

    [Authorize]
    [HttpPost("{clubId:guid}/join")]
    public async Task<ActionResult<ClubJoinResponseDto>> JoinClub(Guid clubId)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        var response = await _clubService.JoinClubAsync(clubId, userId.Value);
        if (response == null)
        {
            return NotFound(new { Message = "Club not found." });
        }

        return Ok(response);
    }

    [Authorize]
    [HttpGet("{clubId:guid}/requests")]
    public async Task<ActionResult<IEnumerable<ClubMemberRequestDto>>> GetPendingRequests(Guid clubId)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        var (result, requests) = await _clubService.GetPendingRequestsAsync(clubId, userId.Value);
        return result switch
        {
            ClubActionResult.NotFound => NotFound(new { Message = "Club not found." }),
            ClubActionResult.Forbidden => Forbid(),
            ClubActionResult.Success => Ok(requests),
            _ => BadRequest()
        };
    }

    [Authorize]
    [HttpPut("{clubId:guid}/requests/{userId:guid}")]
    public async Task<ActionResult<ClubMemberRequestDto>> ReviewJoinRequest(
        Guid clubId,
        Guid userId,
        [FromBody] ReviewClubRequestDto dto)
    {
        var currentUserId = GetCurrentUserId();
        if (!currentUserId.HasValue) return Unauthorized();

        var (result, request) = await _clubService.ReviewJoinRequestAsync(clubId, userId, dto.Approve, currentUserId.Value);
        return result switch
        {
            ClubActionResult.NotFound => NotFound(new { Message = "Club or membership request not found." }),
            ClubActionResult.Forbidden => Forbid(),
            ClubActionResult.Success => Ok(request),
            _ => BadRequest()
        };
    }

    [Authorize]
    [HttpPut("{clubId:guid}/mode")]
    public async Task<ActionResult<SpotClubDto>> UpdateAccessMode(
        Guid clubId,
        [FromBody] UpdateClubAccessModeDto dto)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        var (result, club) = await _clubService.UpdateAccessModeAsync(clubId, dto.AccessMode, userId.Value);
        return result switch
        {
            ClubActionResult.NotFound => NotFound(new { Message = "Club not found." }),
            ClubActionResult.Forbidden => Forbid(),
            ClubActionResult.Success => Ok(club),
            _ => BadRequest()
        };
    }

    [HttpGet("{clubId:guid}/announcements")]
    public async Task<ActionResult<IEnumerable<ClubAnnouncementDto>>> GetAnnouncements(Guid clubId)
    {
        var announcements = await _clubService.GetAnnouncementsAsync(clubId);
        if (announcements == null)
        {
            return NotFound(new { Message = "Club not found." });
        }

        return Ok(announcements);
    }

    [Authorize]
    [HttpPost("{clubId:guid}/announcements")]
    public async Task<ActionResult<ClubAnnouncementDto>> CreateAnnouncement(
        Guid clubId,
        [FromBody] CreateClubAnnouncementDto dto)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        var (result, announcement) = await _clubService.CreateAnnouncementAsync(clubId, dto, userId.Value);
        return result switch
        {
            ClubActionResult.NotFound => NotFound(new { Message = "Club not found." }),
            ClubActionResult.Forbidden => Forbid(),
            ClubActionResult.Success => CreatedAtAction(nameof(GetAnnouncements), new { clubId }, announcement),
            _ => BadRequest()
        };
    }

    private Guid? GetCurrentUserId()
    {
        var userIdStr = User?.FindFirstValue(ClaimTypes.NameIdentifier)
            ?? User?.FindFirstValue("sub");
        return Guid.TryParse(userIdStr, out var userId) ? userId : null;
    }
}
