using System.Security.Claims;
using KiteSocial.API.DTOs.Auth;
using KiteSocial.API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace KiteSocial.API.Controllers;

[ApiController]
[Route("api/[controller]")]
[EnableRateLimiting("auth-limit")]
public class AuthController : ControllerBase
{
    private readonly IAuthService _authService;

    public AuthController(IAuthService authService)
    {
        _authService = authService;
    }

    [HttpPost("register")]
    public async Task<ActionResult<AuthResponseDto>> Register([FromBody] RegisterDto dto)
    {
        var result = await _authService.RegisterAsync(dto);
        return ToActionResult(result);
    }

    [HttpPost("login")]
    public async Task<ActionResult<AuthResponseDto>> Login([FromBody] LoginDto dto)
    {
        var result = await _authService.LoginAsync(dto);
        return ToActionResult(result);
    }

    [HttpPost("refresh")]
    public async Task<ActionResult<AuthResponseDto>> Refresh([FromBody] RefreshTokenDto dto)
    {
        var result = await _authService.RefreshAsync(dto);
        return ToActionResult(result);
    }

    [HttpPost("revoke")]
    public async Task<ActionResult<AuthMessageDto>> Revoke([FromBody] RevokeTokenDto dto)
    {
        var result = await _authService.RevokeAsync(dto);
        return ToActionResult(result);
    }

    [HttpPost("forgot-password")]
    public async Task<ActionResult<AuthMessageDto>> ForgotPassword([FromBody] ForgotPasswordDto dto)
    {
        var result = await _authService.ForgotPasswordAsync(dto);
        return ToActionResult(result);
    }

    [HttpPost("reset-password")]
    public async Task<ActionResult<AuthMessageDto>> ResetPassword([FromBody] ResetPasswordDto dto)
    {
        var result = await _authService.ResetPasswordAsync(dto);
        return ToActionResult(result);
    }

    [HttpPost("external/google")]
    public async Task<ActionResult<AuthResponseDto>> ExternalGoogle([FromBody] ExternalLoginDto dto)
    {
        var result = await _authService.ExternalLoginAsync("google", dto);
        return ToActionResult(result);
    }

    [HttpPost("external/apple")]
    public async Task<ActionResult<AuthResponseDto>> ExternalApple([FromBody] ExternalLoginDto dto)
    {
        var result = await _authService.ExternalLoginAsync("apple", dto);
        return ToActionResult(result);
    }

    [Authorize]
    [HttpGet("me")]
    public async Task<ActionResult<UserDto>> GetCurrentUser()
    {
        var userIdStr = User?.FindFirstValue(ClaimTypes.NameIdentifier);
        if (!Guid.TryParse(userIdStr, out var userId))
        {
            return Unauthorized();
        }

        var result = await _authService.GetCurrentUserAsync(userId);
        return ToActionResult(result);
    }

    private ActionResult<T> ToActionResult<T>(AuthOperationResult<T> result)
    {
        return result.Status switch
        {
            AuthOperationStatus.Success => Ok(result.Data),
            AuthOperationStatus.BadRequest => result.Errors != null
                ? BadRequest(new { Errors = result.Errors, Message = result.Message })
                : BadRequest(new { Message = result.Message }),
            AuthOperationStatus.Unauthorized => Unauthorized(new { Message = result.Message }),
            AuthOperationStatus.NotFound => NotFound(new { Message = result.Message }),
            AuthOperationStatus.LockedOut => StatusCode(StatusCodes.Status423Locked, new { Message = result.Message }),
            AuthOperationStatus.NotConfigured => StatusCode(
                StatusCodes.Status501NotImplemented,
                new ProblemDetails
                {
                    Title = "External login is not configured",
                    Detail = result.Message ?? "Set GOOGLE_CLIENT_ID / APPLE_CLIENT_ID to enable.",
                    Status = StatusCodes.Status501NotImplemented
                }),
            _ => BadRequest(new { Message = result.Message })
        };
    }
}
