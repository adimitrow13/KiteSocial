using KiteSocial.API.DTOs.Media;

namespace KiteSocial.API.Services.Interfaces;

public interface IMediaService
{
    Task<(PresignMediaResponseDto? Response, string? ErrorMessage)> CreatePresignedUploadAsync(
        PresignMediaRequestDto dto,
        Guid userId);
}
