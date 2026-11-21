using KiteSocial.API.DTOs.Auth;

namespace KiteSocial.API.Services.Interfaces;

public enum AuthOperationStatus
{
    Success,
    BadRequest,
    Unauthorized,
    NotFound,
    LockedOut,
    NotConfigured
}

public record AuthOperationResult<T>(
    AuthOperationStatus Status,
    T? Data = default,
    string? Message = null,
    IEnumerable<string>? Errors = null);

public record ExternalAuthUserInfo(
    string Provider,
    string Subject,
    string Email,
    string? FullName);

public enum ExternalAuthVerifyStatus
{
    Success,
    NotConfigured,
    InvalidToken
}

public record ExternalAuthVerifyResult(
    ExternalAuthVerifyStatus Status,
    ExternalAuthUserInfo? UserInfo = null,
    string? ErrorMessage = null);

public interface IExternalAuthVerifier
{
    Task<ExternalAuthVerifyResult> VerifyAsync(
        string provider,
        string idToken,
        string? fullNameHint,
        CancellationToken cancellationToken = default);
}

public interface IAuthService
{
    Task<AuthOperationResult<AuthResponseDto>> RegisterAsync(RegisterDto dto);
    Task<AuthOperationResult<AuthResponseDto>> LoginAsync(LoginDto dto);
    Task<AuthOperationResult<AuthResponseDto>> RefreshAsync(RefreshTokenDto dto);
    Task<AuthOperationResult<AuthMessageDto>> RevokeAsync(RevokeTokenDto dto);
    Task<AuthOperationResult<AuthMessageDto>> ForgotPasswordAsync(ForgotPasswordDto dto);
    Task<AuthOperationResult<AuthMessageDto>> ResetPasswordAsync(ResetPasswordDto dto);
    Task<AuthOperationResult<AuthResponseDto>> ExternalLoginAsync(string provider, ExternalLoginDto dto);
    Task<AuthOperationResult<UserDto>> GetCurrentUserAsync(Guid userId);
}
