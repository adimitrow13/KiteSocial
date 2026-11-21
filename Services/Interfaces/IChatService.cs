using KiteSocial.API.DTOs.Chat;

namespace KiteSocial.API.Services.Interfaces;

public enum ChatActionResult
{
    Success,
    ClubNotFound,
    Forbidden
}

public interface IChatService
{
    Task<IEnumerable<ChatMessageDto>> GetCountryMessagesAsync(string country, int limit = 50);
    Task<ChatMessageDto> SendCountryMessageAsync(string country, SendChatMessageDto dto, Guid userId);
    Task<(ChatActionResult Result, IEnumerable<ChatMessageDto>? Messages)> GetClubMessagesAsync(Guid clubId, Guid userId, int limit = 50);
    Task<(ChatActionResult Result, ChatMessageDto? Message)> SendClubMessageAsync(Guid clubId, SendChatMessageDto dto, Guid userId);
    Task<bool> IsApprovedClubMemberAsync(Guid clubId, Guid userId);
}
