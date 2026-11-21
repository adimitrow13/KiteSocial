using System.Security.Claims;
using KiteSocial.API.DTOs.Chat;
using KiteSocial.API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;

namespace KiteSocial.API.Hubs;

[Authorize]
public class ChatHub : Hub
{
    private readonly IChatService _chatService;

    public ChatHub(IChatService chatService)
    {
        _chatService = chatService;
    }

    public static string GetCountryGroupName(string country) => $"country:{country.Trim()}";
    public static string GetClubGroupName(Guid clubId) => $"club:{clubId}";

    public async Task JoinCountryChannel(string country)
    {
        if (string.IsNullOrWhiteSpace(country))
        {
            throw new HubException("Country name is required.");
        }

        await Groups.AddToGroupAsync(Context.ConnectionId, GetCountryGroupName(country));
    }

    public async Task LeaveCountryChannel(string country)
    {
        if (string.IsNullOrWhiteSpace(country)) return;
        await Groups.RemoveFromGroupAsync(Context.ConnectionId, GetCountryGroupName(country));
    }

    public async Task JoinClubChannel(Guid clubId)
    {
        var userId = GetCurrentUserId();
        var isApproved = await _chatService.IsApprovedClubMemberAsync(clubId, userId);
        if (!isApproved)
        {
            throw new HubException("Forbidden: Approved club membership required.");
        }

        await Groups.AddToGroupAsync(Context.ConnectionId, GetClubGroupName(clubId));
    }

    public async Task LeaveClubChannel(Guid clubId)
    {
        await Groups.RemoveFromGroupAsync(Context.ConnectionId, GetClubGroupName(clubId));
    }

    public async Task SendCountryMessage(string country, string content, string? mediaUrl = null)
    {
        if (string.IsNullOrWhiteSpace(country))
        {
            throw new HubException("Country name is required.");
        }

        if (string.IsNullOrWhiteSpace(content))
        {
            throw new HubException("Message content is required.");
        }

        if (content.Trim().Length > 2000)
        {
            throw new HubException("Message content cannot exceed 2000 characters.");
        }

        var userId = GetCurrentUserId();
        var message = await _chatService.SendCountryMessageAsync(
            country,
            new SendChatMessageDto { Content = content, MediaUrl = mediaUrl },
            userId);

        await Clients.Group(GetCountryGroupName(country)).SendAsync("ReceiveMessage", message);
    }

    public async Task SendClubMessage(Guid clubId, string content, string? mediaUrl = null)
    {
        if (string.IsNullOrWhiteSpace(content))
        {
            throw new HubException("Message content is required.");
        }

        if (content.Trim().Length > 2000)
        {
            throw new HubException("Message content cannot exceed 2000 characters.");
        }

        var userId = GetCurrentUserId();
        var (result, message) = await _chatService.SendClubMessageAsync(
            clubId,
            new SendChatMessageDto { Content = content, MediaUrl = mediaUrl },
            userId);

        if (result == ChatActionResult.ClubNotFound)
        {
            throw new HubException("Club not found.");
        }

        if (result == ChatActionResult.Forbidden || message == null)
        {
            throw new HubException("Forbidden: Approved club membership required.");
        }

        await Clients.Group(GetClubGroupName(clubId)).SendAsync("ReceiveMessage", message);
    }

    private Guid GetCurrentUserId()
    {
        var userIdStr = Context.User?.FindFirstValue(ClaimTypes.NameIdentifier)
            ?? Context.User?.FindFirstValue("sub");

        if (!Guid.TryParse(userIdStr, out var userId))
        {
            throw new HubException("Unauthorized: Invalid user identity.");
        }

        return userId;
    }
}
