using System.ComponentModel.DataAnnotations;

namespace KiteSocial.API.DTOs.Auth;

public class RefreshTokenDto
{
    [Required]
    public string RefreshToken { get; set; } = string.Empty;
}

public class RevokeTokenDto
{
    [Required]
    public string RefreshToken { get; set; } = string.Empty;
}

public class ForgotPasswordDto
{
    [Required]
    [EmailAddress]
    public string Email { get; set; } = string.Empty;
}

public class ResetPasswordDto
{
    [Required]
    [EmailAddress]
    public string Email { get; set; } = string.Empty;

    [Required]
    public string Token { get; set; } = string.Empty;

    [Required]
    [MinLength(6)]
    public string NewPassword { get; set; } = string.Empty;
}

public class ExternalLoginDto
{
    [Required]
    public string IdToken { get; set; } = string.Empty;

    [MaxLength(100)]
    public string? FullName { get; set; }
}

public class AuthMessageDto
{
    public string Message { get; set; } = string.Empty;
}
