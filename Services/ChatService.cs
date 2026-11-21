using KiteSocial.API.Data;
using KiteSocial.API.DTOs.Chat;
using KiteSocial.API.Models.Entities;
using KiteSocial.API.Services.Interfaces;
using Microsoft.EntityFrameworkCore;

namespace KiteSocial.API.Services;

public class ChatService : IChatService
{
    private readonly KiteSocialDbContext _context;

    public ChatService(KiteSocialDbContext context)
    {
        _context = context;
    }

    public async Task<IEnumerable<ChatMessageDto>> GetCountryMessagesAsync(string country, int limit = 50)
    {
        var normalizedKey = country.Trim();
        var clampedLimit = Math.Clamp(limit, 1, 200);

        var messages = await _context.ChatMessages
            .Include(m => m.User)
            .AsNoTracking()
            .Where(m => m.ChannelType == ChatChannelType.Country && m.ChannelKey == normalizedKey)
            .OrderByDescending(m => m.CreatedAtUtc)
            .Take(clampedLimit)
            .ToListAsync();

        messages.Reverse();

        return messages.Select(MapToDto).ToList();
    }

    public async Task<ChatMessageDto> SendCountryMessageAsync(string country, SendChatMessageDto dto, Guid userId)
    {
        var normalizedKey = country.Trim();

        var message = new ChatMessage
        {
            ChannelType = ChatChannelType.Country,
            ChannelKey = normalizedKey,
            ClubId = null,
            UserId = userId,
            Content = dto.Content.Trim(),
            MediaUrl = string.IsNullOrWhiteSpace(dto.MediaUrl) ? null : dto.MediaUrl.Trim(),
            CreatedAtUtc = DateTime.UtcNow
        };

        _context.ChatMessages.Add(message);
        await _context.SaveChangesAsync();

        var user = await _context.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId);
        return MapToDto(message, user);
    }

    public async Task<(ChatActionResult Result, IEnumerable<ChatMessageDto>? Messages)> GetClubMessagesAsync(
        Guid clubId,
        Guid userId,
        int limit = 50)
    {
        var clubExists = await _context.SpotClubs.AnyAsync(c => c.Id == clubId);
        if (!clubExists) return (ChatActionResult.ClubNotFound, null);

        if (!await IsApprovedClubMemberAsync(clubId, userId))
        {
            return (ChatActionResult.Forbidden, null);
        }

        var clampedLimit = Math.Clamp(limit, 1, 200);

        var messages = await _context.ChatMessages
            .Include(m => m.User)
            .AsNoTracking()
            .Where(m => m.ChannelType == ChatChannelType.Club && m.ClubId == clubId)
            .OrderByDescending(m => m.CreatedAtUtc)
            .Take(clampedLimit)
            .ToListAsync();

        messages.Reverse();

        return (ChatActionResult.Success, messages.Select(MapToDto).ToList());
    }

    public async Task<(ChatActionResult Result, ChatMessageDto? Message)> SendClubMessageAsync(
        Guid clubId,
        SendChatMessageDto dto,
        Guid userId)
    {
        var clubExists = await _context.SpotClubs.AnyAsync(c => c.Id == clubId);
        if (!clubExists) return (ChatActionResult.ClubNotFound, null);

        if (!await IsApprovedClubMemberAsync(clubId, userId))
        {
            return (ChatActionResult.Forbidden, null);
        }

        var message = new ChatMessage
        {
            ChannelType = ChatChannelType.Club,
            ChannelKey = clubId.ToString(),
            ClubId = clubId,
            UserId = userId,
            Content = dto.Content.Trim(),
            MediaUrl = string.IsNullOrWhiteSpace(dto.MediaUrl) ? null : dto.MediaUrl.Trim(),
            CreatedAtUtc = DateTime.UtcNow
        };

        _context.ChatMessages.Add(message);
        await _context.SaveChangesAsync();

        var user = await _context.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId);
        return (ChatActionResult.Success, MapToDto(message, user));
    }

    public Task<bool> IsApprovedClubMemberAsync(Guid clubId, Guid userId)
    {
        return _context.ClubMemberships.AnyAsync(m =>
            m.ClubId == clubId &&
            m.UserId == userId &&
            m.Status == ClubMembershipStatus.Approved);
    }

    private static ChatMessageDto MapToDto(ChatMessage message)
        => MapToDto(message, message.User);

    private static ChatMessageDto MapToDto(ChatMessage message, ApplicationUser? user)
    {
        return new ChatMessageDto
        {
            Id = message.Id,
            ChannelType = message.ChannelType,
            ChannelKey = message.ChannelKey,
            ClubId = message.ClubId,
            UserId = message.UserId,
            UserName = user?.UserName ?? string.Empty,
            UserFullName = user?.FullName ?? string.Empty,
            UserAvatarUrl = user?.AvatarUrl,
            Content = message.Content,
            MediaUrl = message.MediaUrl,
            CreatedAtUtc = message.CreatedAtUtc
        };
    }
}
