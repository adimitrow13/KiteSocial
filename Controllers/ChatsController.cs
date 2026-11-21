using System.Security.Claims;
using KiteSocial.API.DTOs.Chat;
using KiteSocial.API.Hubs;
using KiteSocial.API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.SignalR;

namespace KiteSocial.API.Controllers;

[ApiController]
[Route("api/[controller]")]
public class ChatsController : ControllerBase
{
    private readonly IChatService _chatService;
    private readonly IHubContext<ChatHub>? _hubContext;

    public ChatsController(IChatService chatService, IHubContext<ChatHub>? hubContext = null)
    {
        _chatService = chatService;
        _hubContext = hubContext;
    }

    [HttpGet("country/{country}")]
    public async Task<ActionResult<IEnumerable<ChatMessageDto>>> GetCountryMessages(
        string country,
        [FromQuery] int limit = 50)
    {
        if (string.IsNullOrWhiteSpace(country))
        {
            return BadRequest(new { Message = "Country is required." });
        }

        var messages = await _chatService.GetCountryMessagesAsync(country, limit);
        return Ok(messages);
    }

    [Authorize]
    [HttpPost("country/{country}")]
    public async Task<ActionResult<ChatMessageDto>> SendCountryMessage(
        string country,
        [FromBody] SendChatMessageDto dto)
    {
        if (string.IsNullOrWhiteSpace(country))
        {
            return BadRequest(new { Message = "Country is required." });
        }

        if (string.IsNullOrWhiteSpace(dto.Content))
        {
            return BadRequest(new { Message = "Message content is required." });
        }

        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        var message = await _chatService.SendCountryMessageAsync(country, dto, userId.Value);

        if (_hubContext != null)
        {
            await _hubContext.Clients
                .Group(ChatHub.GetCountryGroupName(country))
                .SendAsync("ReceiveMessage", message);
        }

        return CreatedAtAction(nameof(GetCountryMessages), new { country = country.Trim() }, message);
    }

    [Authorize]
    [HttpGet("club/{clubId:guid}")]
    public async Task<ActionResult<IEnumerable<ChatMessageDto>>> GetClubMessages(
        Guid clubId,
        [FromQuery] int limit = 50)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        var (result, messages) = await _chatService.GetClubMessagesAsync(clubId, userId.Value, limit);
        return result switch
        {
            ChatActionResult.ClubNotFound => NotFound(new { Message = "Club not found." }),
            ChatActionResult.Forbidden => Forbid(),
            ChatActionResult.Success => Ok(messages),
            _ => BadRequest()
        };
    }

    [Authorize]
    [HttpPost("club/{clubId:guid}")]
    public async Task<ActionResult<ChatMessageDto>> SendClubMessage(
        Guid clubId,
        [FromBody] SendChatMessageDto dto)
    {
        if (string.IsNullOrWhiteSpace(dto.Content))
        {
            return BadRequest(new { Message = "Message content is required." });
        }

        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        var (result, message) = await _chatService.SendClubMessageAsync(clubId, dto, userId.Value);
        if (result == ChatActionResult.ClubNotFound)
        {
            return NotFound(new { Message = "Club not found." });
        }

        if (result == ChatActionResult.Forbidden || message == null)
        {
            return Forbid();
        }

        if (_hubContext != null)
        {
            await _hubContext.Clients
                .Group(ChatHub.GetClubGroupName(clubId))
                .SendAsync("ReceiveMessage", message);
        }

        return CreatedAtAction(nameof(GetClubMessages), new { clubId }, message);
    }

    private Guid? GetCurrentUserId()
    {
        var userIdStr = User?.FindFirstValue(ClaimTypes.NameIdentifier)
            ?? User?.FindFirstValue("sub");
        return Guid.TryParse(userIdStr, out var userId) ? userId : null;
    }
}
