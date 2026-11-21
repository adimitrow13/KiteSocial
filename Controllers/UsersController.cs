using System.Security.Claims;
using KiteSocial.API.DTOs.Auth;
using KiteSocial.API.DTOs.Users;
using KiteSocial.API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace KiteSocial.API.Controllers;

[ApiController]
[Route("api/[controller]")]
public class UsersController : ControllerBase
{
    private readonly IUserService _userService;

    public UsersController(IUserService userService)
    {
        _userService = userService;
    }

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<PublicUserProfileDto>> GetProfile(Guid id)
    {
        var profile = await _userService.GetPublicProfileAsync(id, GetCurrentUserId());
        if (profile == null)
        {
            return NotFound(new { Message = "User not found." });
        }

        return Ok(profile);
    }

    [Authorize]
    [HttpPut("me")]
    public async Task<ActionResult<UserDto>> UpdateProfile([FromBody] UpdateProfileDto dto)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        var (user, errorMessage) = await _userService.UpdateProfileAsync(userId.Value, dto);
        if (errorMessage != null)
        {
            return errorMessage == "User not found."
                ? NotFound(new { Message = errorMessage })
                : BadRequest(new { Message = errorMessage });
        }

        return Ok(user);
    }

    [Authorize]
    [HttpPost("{id:guid}/follow")]
    public async Task<ActionResult<FollowResponseDto>> FollowUser(Guid id)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        var result = await _userService.FollowUserAsync(userId.Value, id);
        return result.Status switch
        {
            FollowOperationStatus.SelfFollowNotAllowed => BadRequest(new { Message = result.ErrorMessage }),
            FollowOperationStatus.NotFound => NotFound(new { Message = result.ErrorMessage }),
            FollowOperationStatus.Success => Ok(result.Data),
            _ => BadRequest()
        };
    }

    [Authorize]
    [HttpDelete("{id:guid}/follow")]
    public async Task<ActionResult<FollowResponseDto>> UnfollowUser(Guid id)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        var result = await _userService.UnfollowUserAsync(userId.Value, id);
        return result.Status switch
        {
            FollowOperationStatus.SelfFollowNotAllowed => BadRequest(new { Message = result.ErrorMessage }),
            FollowOperationStatus.NotFound => NotFound(new { Message = result.ErrorMessage }),
            FollowOperationStatus.Success => Ok(result.Data),
            _ => BadRequest()
        };
    }

    [HttpGet("{id:guid}/followers")]
    public async Task<ActionResult<IEnumerable<UserSummaryDto>>> GetFollowers(Guid id)
    {
        var followers = await _userService.GetFollowersAsync(id, GetCurrentUserId());
        if (followers == null)
        {
            return NotFound(new { Message = "User not found." });
        }

        return Ok(followers);
    }

    [HttpGet("{id:guid}/following")]
    public async Task<ActionResult<IEnumerable<UserSummaryDto>>> GetFollowing(Guid id)
    {
        var following = await _userService.GetFollowingAsync(id, GetCurrentUserId());
        if (following == null)
        {
            return NotFound(new { Message = "User not found." });
        }

        return Ok(following);
    }

    [HttpGet("search")]
    public async Task<ActionResult<IEnumerable<UserSummaryDto>>> SearchUsers([FromQuery] string? q)
    {
        var users = await _userService.SearchUsersAsync(q, GetCurrentUserId());
        return Ok(users);
    }

    private Guid? GetCurrentUserId()
    {
        var userIdStr = User?.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(userIdStr, out var userId) ? userId : null;
    }
}
