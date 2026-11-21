using System.Security.Claims;
using KiteSocial.API.DTOs.Media;
using KiteSocial.API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace KiteSocial.API.Controllers;

[ApiController]
[Route("api/[controller]")]
public class MediaController : ControllerBase
{
    private readonly IMediaService _mediaService;

    public MediaController(IMediaService mediaService)
    {
        _mediaService = mediaService;
    }

    [Authorize]
    [HttpPost("presign")]
    public async Task<ActionResult<PresignMediaResponseDto>> PresignUpload([FromBody] PresignMediaRequestDto dto)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        var (response, errorMessage) = await _mediaService.CreatePresignedUploadAsync(dto, userId.Value);
        if (errorMessage != null)
        {
            return BadRequest(new { Message = errorMessage });
        }

        return Ok(response);
    }

    private Guid? GetCurrentUserId()
    {
        var userIdStr = User?.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(userIdStr, out var userId) ? userId : null;
    }
}
