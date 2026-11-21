using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using KiteSocial.API.Data;
using KiteSocial.API.DTOs.Auth;
using KiteSocial.API.Models.Entities;
using KiteSocial.API.Services.Interfaces;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Hosting;

namespace KiteSocial.API.Services;

public class ConfiguredExternalAuthVerifier : IExternalAuthVerifier
{
    private readonly IConfiguration _config;
    private readonly ILogger<ConfiguredExternalAuthVerifier> _logger;

    public ConfiguredExternalAuthVerifier(
        IConfiguration config,
        ILogger<ConfiguredExternalAuthVerifier> logger)
    {
        _config = config;
        _logger = logger;
    }

    public Task<ExternalAuthVerifyResult> VerifyAsync(
        string provider,
        string idToken,
        string? fullNameHint,
        CancellationToken cancellationToken = default)
    {
        var normalizedProvider = provider.Trim().ToLowerInvariant();
        var clientId = normalizedProvider switch
        {
            "google" => Environment.GetEnvironmentVariable("GOOGLE_CLIENT_ID")
                ?? _config["Authentication:Google:ClientId"]
                ?? _config["Google:ClientId"],
            "apple" => Environment.GetEnvironmentVariable("APPLE_CLIENT_ID")
                ?? _config["Authentication:Apple:ClientId"]
                ?? _config["Apple:ClientId"],
            _ => null
        };

        if (string.IsNullOrWhiteSpace(clientId))
        {
            return Task.FromResult(new ExternalAuthVerifyResult(
                ExternalAuthVerifyStatus.NotConfigured,
                ErrorMessage: "Set GOOGLE_CLIENT_ID / APPLE_CLIENT_ID to enable."));
        }

        if (string.IsNullOrWhiteSpace(idToken))
        {
            return Task.FromResult(new ExternalAuthVerifyResult(
                ExternalAuthVerifyStatus.InvalidToken,
                ErrorMessage: "External ID token is required."));
        }

        var handler = new JwtSecurityTokenHandler();
        if (!handler.CanReadToken(idToken))
        {
            return Task.FromResult(new ExternalAuthVerifyResult(
                ExternalAuthVerifyStatus.InvalidToken,
                ErrorMessage: "Invalid external ID token format."));
        }

        JwtSecurityToken jwt;
        try
        {
            jwt = handler.ReadJwtToken(idToken);
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Failed to parse external ID token for provider {Provider}.", normalizedProvider);
            return Task.FromResult(new ExternalAuthVerifyResult(
                ExternalAuthVerifyStatus.InvalidToken,
                ErrorMessage: "Invalid external ID token."));
        }

        if (jwt.ValidTo != DateTime.MinValue && jwt.ValidTo <= DateTime.UtcNow)
        {
            return Task.FromResult(new ExternalAuthVerifyResult(
                ExternalAuthVerifyStatus.InvalidToken,
                ErrorMessage: "External ID token has expired."));
        }

        if (jwt.Audiences.Any() && !jwt.Audiences.Contains(clientId, StringComparer.Ordinal))
        {
            return Task.FromResult(new ExternalAuthVerifyResult(
                ExternalAuthVerifyStatus.InvalidToken,
                ErrorMessage: "External ID token audience mismatch."));
        }

        var subject = jwt.Subject
            ?? jwt.Claims.FirstOrDefault(c => c.Type == ClaimTypes.NameIdentifier)?.Value;
        var email = jwt.Claims.FirstOrDefault(c => c.Type == "email" || c.Type == ClaimTypes.Email)?.Value;
        var tokenName = jwt.Claims.FirstOrDefault(c => c.Type == "name" || c.Type == ClaimTypes.Name)?.Value;

        if (string.IsNullOrWhiteSpace(subject) || string.IsNullOrWhiteSpace(email))
        {
            return Task.FromResult(new ExternalAuthVerifyResult(
                ExternalAuthVerifyStatus.InvalidToken,
                ErrorMessage: "External ID token is missing required subject or email claims."));
        }

        return Task.FromResult(new ExternalAuthVerifyResult(
            ExternalAuthVerifyStatus.Success,
            new ExternalAuthUserInfo(
                normalizedProvider,
                subject,
                email,
                !string.IsNullOrWhiteSpace(fullNameHint) ? fullNameHint.Trim() : tokenName)));
    }
}

public class AuthService : IAuthService
{
    private readonly UserManager<ApplicationUser> _userManager;
    private readonly SignInManager<ApplicationUser> _signInManager;
    private readonly ITokenService _tokenService;
    private readonly KiteSocialDbContext _context;
    private readonly IExternalAuthVerifier _externalAuthVerifier;
    private readonly IHostEnvironment _environment;
    private readonly ILogger<AuthService> _logger;

    public AuthService(
        UserManager<ApplicationUser> userManager,
        SignInManager<ApplicationUser> signInManager,
        ITokenService tokenService,
        KiteSocialDbContext context,
        IExternalAuthVerifier externalAuthVerifier,
        IHostEnvironment environment,
        ILogger<AuthService> logger)
    {
        _userManager = userManager;
        _signInManager = signInManager;
        _tokenService = tokenService;
        _context = context;
        _externalAuthVerifier = externalAuthVerifier;
        _environment = environment;
        _logger = logger;
    }

    public async Task<AuthOperationResult<AuthResponseDto>> RegisterAsync(RegisterDto dto)
    {
        if (await _userManager.Users.AnyAsync(u => u.Email == dto.Email))
        {
            return new AuthOperationResult<AuthResponseDto>(
                AuthOperationStatus.BadRequest,
                Message: "Email is already in use.");
        }

        if (await _userManager.Users.AnyAsync(u => u.UserName == dto.Username))
        {
            return new AuthOperationResult<AuthResponseDto>(
                AuthOperationStatus.BadRequest,
                Message: "Username is already taken.");
        }

        var user = new ApplicationUser
        {
            Email = dto.Email,
            UserName = dto.Username,
            FullName = dto.FullName,
            SkillLevel = dto.SkillLevel,
            CreatedAtUtc = DateTime.UtcNow
        };

        var result = await _userManager.CreateAsync(user, dto.Password);
        if (!result.Succeeded)
        {
            return new AuthOperationResult<AuthResponseDto>(
                AuthOperationStatus.BadRequest,
                Errors: result.Errors.Select(e => e.Description));
        }

        var response = await IssueAuthResponseAsync(user);
        return new AuthOperationResult<AuthResponseDto>(AuthOperationStatus.Success, response);
    }

    public async Task<AuthOperationResult<AuthResponseDto>> LoginAsync(LoginDto dto)
    {
        var user = await _userManager.Users
            .Include(u => u.HomeSpot)
            .FirstOrDefaultAsync(u => u.UserName == dto.UsernameOrEmail || u.Email == dto.UsernameOrEmail);

        if (user == null)
        {
            return new AuthOperationResult<AuthResponseDto>(
                AuthOperationStatus.Unauthorized,
                Message: "Invalid username/email or password.");
        }

        var result = await _signInManager.CheckPasswordSignInAsync(user, dto.Password, lockoutOnFailure: true);
        if (result.IsLockedOut)
        {
            return new AuthOperationResult<AuthResponseDto>(
                AuthOperationStatus.LockedOut,
                Message: "Account is locked due to too many failed attempts. Please try again in 15 minutes.");
        }

        if (!result.Succeeded)
        {
            return new AuthOperationResult<AuthResponseDto>(
                AuthOperationStatus.Unauthorized,
                Message: "Invalid username/email or password.");
        }

        var response = await IssueAuthResponseAsync(user);
        return new AuthOperationResult<AuthResponseDto>(AuthOperationStatus.Success, response);
    }

    public async Task<AuthOperationResult<AuthResponseDto>> RefreshAsync(RefreshTokenDto dto)
    {
        if (string.IsNullOrWhiteSpace(dto.RefreshToken))
        {
            return new AuthOperationResult<AuthResponseDto>(
                AuthOperationStatus.Unauthorized,
                Message: "Invalid refresh token.");
        }

        var tokenHash = _tokenService.HashToken(dto.RefreshToken);
        var existingToken = await _context.RefreshTokens
            .Include(rt => rt.User)
            .ThenInclude(u => u.HomeSpot)
            .FirstOrDefaultAsync(rt => rt.TokenHash == tokenHash);

        if (existingToken == null)
        {
            return new AuthOperationResult<AuthResponseDto>(
                AuthOperationStatus.Unauthorized,
                Message: "Invalid refresh token.");
        }

        var now = DateTime.UtcNow;

        // Reuse detection: revoked or already rotated token used again -> revoke entire active family
        if (existingToken.RevokedAtUtc.HasValue || !string.IsNullOrEmpty(existingToken.ReplacedByTokenHash))
        {
            var activeFamilyTokens = await _context.RefreshTokens
                .Where(rt => rt.UserId == existingToken.UserId
                    && rt.RevokedAtUtc == null
                    && (existingToken.FamilyId == Guid.Empty || rt.FamilyId == existingToken.FamilyId))
                .ToListAsync();

            foreach (var token in activeFamilyTokens)
            {
                token.RevokedAtUtc = now;
                token.RevokedReason = "Refresh token reuse detected";
            }

            await _context.SaveChangesAsync();

            _logger.LogWarning(
                "Refresh token reuse detected for user {UserId} (family {FamilyId}). Revoked {Count} active tokens.",
                existingToken.UserId,
                existingToken.FamilyId,
                activeFamilyTokens.Count);

            return new AuthOperationResult<AuthResponseDto>(
                AuthOperationStatus.Unauthorized,
                Message: "Refresh token reuse detected. Active session tokens have been revoked.");
        }

        if (existingToken.ExpiresAtUtc <= now)
        {
            existingToken.RevokedAtUtc = now;
            existingToken.RevokedReason = "Expired";
            await _context.SaveChangesAsync();

            return new AuthOperationResult<AuthResponseDto>(
                AuthOperationStatus.Unauthorized,
                Message: "Refresh token has expired.");
        }

        if (await _userManager.IsLockedOutAsync(existingToken.User))
        {
            return new AuthOperationResult<AuthResponseDto>(
                AuthOperationStatus.LockedOut,
                Message: "Account is locked due to too many failed attempts. Please try again in 15 minutes.");
        }

        var (accessToken, expiresAtUtc) = _tokenService.CreateToken(existingToken.User);
        var (newRefreshToken, refreshExpiresAtUtc) = _tokenService.CreateRefreshToken();
        var newRefreshTokenHash = _tokenService.HashToken(newRefreshToken);
        var familyId = existingToken.FamilyId != Guid.Empty ? existingToken.FamilyId : Guid.NewGuid();

        existingToken.RevokedAtUtc = now;
        existingToken.ReplacedByTokenHash = newRefreshTokenHash;
        existingToken.RevokedReason = "Rotated";

        _context.RefreshTokens.Add(new RefreshToken
        {
            UserId = existingToken.UserId,
            TokenHash = newRefreshTokenHash,
            FamilyId = familyId,
            ExpiresAtUtc = refreshExpiresAtUtc,
            CreatedAtUtc = now
        });

        await _context.SaveChangesAsync();

        var response = new AuthResponseDto
        {
            Token = accessToken,
            ExpiresAtUtc = expiresAtUtc,
            RefreshToken = newRefreshToken,
            RefreshTokenExpiresAtUtc = refreshExpiresAtUtc,
            User = MapToUserDto(existingToken.User)
        };

        return new AuthOperationResult<AuthResponseDto>(AuthOperationStatus.Success, response);
    }

    public async Task<AuthOperationResult<AuthMessageDto>> RevokeAsync(RevokeTokenDto dto)
    {
        if (string.IsNullOrWhiteSpace(dto.RefreshToken))
        {
            return new AuthOperationResult<AuthMessageDto>(
                AuthOperationStatus.BadRequest,
                Message: "Refresh token is required.");
        }

        var tokenHash = _tokenService.HashToken(dto.RefreshToken);
        var existingToken = await _context.RefreshTokens
            .FirstOrDefaultAsync(rt => rt.TokenHash == tokenHash);

        if (existingToken != null && !existingToken.RevokedAtUtc.HasValue)
        {
            existingToken.RevokedAtUtc = DateTime.UtcNow;
            existingToken.RevokedReason = "Revoked by user";
            await _context.SaveChangesAsync();
        }

        return new AuthOperationResult<AuthMessageDto>(
            AuthOperationStatus.Success,
            new AuthMessageDto { Message = "Refresh token revoked." });
    }

    public async Task<AuthOperationResult<AuthMessageDto>> ForgotPasswordAsync(ForgotPasswordDto dto)
    {
        var user = await _userManager.FindByEmailAsync(dto.Email.Trim());
        if (user != null)
        {
            var resetToken = await _userManager.GeneratePasswordResetTokenAsync(user);
            if (_environment.IsDevelopment())
            {
                _logger.LogInformation(
                    "Development password reset token for {Email}: {ResetToken}",
                    user.Email,
                    resetToken);
            }
            else
            {
                _logger.LogInformation("Password reset requested for user {UserId}.", user.Id);
            }
        }

        return new AuthOperationResult<AuthMessageDto>(
            AuthOperationStatus.Success,
            new AuthMessageDto
            {
                Message = "If an account with that email exists, password reset instructions have been sent."
            });
    }

    public async Task<AuthOperationResult<AuthMessageDto>> ResetPasswordAsync(ResetPasswordDto dto)
    {
        var user = await _userManager.FindByEmailAsync(dto.Email.Trim());
        if (user == null)
        {
            return new AuthOperationResult<AuthMessageDto>(
                AuthOperationStatus.BadRequest,
                Message: "Invalid password reset request.");
        }

        var result = await _userManager.ResetPasswordAsync(user, dto.Token, dto.NewPassword);
        if (!result.Succeeded)
        {
            return new AuthOperationResult<AuthMessageDto>(
                AuthOperationStatus.BadRequest,
                Message: "Password reset failed.",
                Errors: result.Errors.Select(e => e.Description));
        }

        var now = DateTime.UtcNow;
        var activeTokens = await _context.RefreshTokens
            .Where(rt => rt.UserId == user.Id && rt.RevokedAtUtc == null)
            .ToListAsync();

        foreach (var token in activeTokens)
        {
            token.RevokedAtUtc = now;
            token.RevokedReason = "Password reset";
        }

        await _context.SaveChangesAsync();

        return new AuthOperationResult<AuthMessageDto>(
            AuthOperationStatus.Success,
            new AuthMessageDto { Message = "Password has been reset successfully." });
    }

    public async Task<AuthOperationResult<AuthResponseDto>> ExternalLoginAsync(string provider, ExternalLoginDto dto)
    {
        var verification = await _externalAuthVerifier.VerifyAsync(provider, dto.IdToken, dto.FullName);

        if (verification.Status == ExternalAuthVerifyStatus.NotConfigured)
        {
            return new AuthOperationResult<AuthResponseDto>(
                AuthOperationStatus.NotConfigured,
                Message: verification.ErrorMessage ?? "Set GOOGLE_CLIENT_ID / APPLE_CLIENT_ID to enable.");
        }

        if (verification.Status == ExternalAuthVerifyStatus.InvalidToken || verification.UserInfo == null)
        {
            return new AuthOperationResult<AuthResponseDto>(
                AuthOperationStatus.Unauthorized,
                Message: verification.ErrorMessage ?? "Invalid external ID token.");
        }

        var info = verification.UserInfo;
        var loginInfo = new UserLoginInfo(info.Provider, info.Subject, info.Provider);

        var user = await _userManager.FindByLoginAsync(info.Provider, info.Subject);
        if (user == null)
        {
            user = await _userManager.FindByEmailAsync(info.Email);
            if (user != null)
            {
                var addLoginResult = await _userManager.AddLoginAsync(user, loginInfo);
                if (!addLoginResult.Succeeded)
                {
                    return new AuthOperationResult<AuthResponseDto>(
                        AuthOperationStatus.BadRequest,
                        Errors: addLoginResult.Errors.Select(e => e.Description));
                }
            }
            else
            {
                var username = await GenerateUniqueUsernameAsync(info.Email);
                var fullName = !string.IsNullOrWhiteSpace(dto.FullName)
                    ? dto.FullName.Trim()
                    : !string.IsNullOrWhiteSpace(info.FullName)
                        ? info.FullName.Trim()
                        : username;

                user = new ApplicationUser
                {
                    Email = info.Email,
                    EmailConfirmed = true,
                    UserName = username,
                    FullName = fullName,
                    SkillLevel = SkillLevel.Beginner,
                    CreatedAtUtc = DateTime.UtcNow
                };

                var createResult = await _userManager.CreateAsync(user);
                if (!createResult.Succeeded)
                {
                    return new AuthOperationResult<AuthResponseDto>(
                        AuthOperationStatus.BadRequest,
                        Errors: createResult.Errors.Select(e => e.Description));
                }

                var addLoginResult = await _userManager.AddLoginAsync(user, loginInfo);
                if (!addLoginResult.Succeeded)
                {
                    return new AuthOperationResult<AuthResponseDto>(
                        AuthOperationStatus.BadRequest,
                        Errors: addLoginResult.Errors.Select(e => e.Description));
                }
            }
        }

        if (user.HomeSpot == null && user.HomeSpotId.HasValue)
        {
            user = await _userManager.Users
                .Include(u => u.HomeSpot)
                .FirstOrDefaultAsync(u => u.Id == user.Id) ?? user;
        }

        if (await _userManager.IsLockedOutAsync(user))
        {
            return new AuthOperationResult<AuthResponseDto>(
                AuthOperationStatus.LockedOut,
                Message: "Account is locked due to too many failed attempts. Please try again in 15 minutes.");
        }

        var response = await IssueAuthResponseAsync(user);
        return new AuthOperationResult<AuthResponseDto>(AuthOperationStatus.Success, response);
    }

    public async Task<AuthOperationResult<UserDto>> GetCurrentUserAsync(Guid userId)
    {
        var user = await _userManager.Users
            .Include(u => u.HomeSpot)
            .FirstOrDefaultAsync(u => u.Id == userId);

        if (user == null)
        {
            return new AuthOperationResult<UserDto>(
                AuthOperationStatus.NotFound,
                Message: "User not found.");
        }

        return new AuthOperationResult<UserDto>(AuthOperationStatus.Success, MapToUserDto(user));
    }

    private async Task<AuthResponseDto> IssueAuthResponseAsync(ApplicationUser user)
    {
        var now = DateTime.UtcNow;
        var (token, expiresAtUtc) = _tokenService.CreateToken(user);
        var (refreshToken, refreshExpiresAtUtc) = _tokenService.CreateRefreshToken();
        var refreshTokenHash = _tokenService.HashToken(refreshToken);

        _context.RefreshTokens.Add(new RefreshToken
        {
            UserId = user.Id,
            TokenHash = refreshTokenHash,
            FamilyId = Guid.NewGuid(),
            ExpiresAtUtc = refreshExpiresAtUtc,
            CreatedAtUtc = now
        });

        await _context.SaveChangesAsync();

        return new AuthResponseDto
        {
            Token = token,
            ExpiresAtUtc = expiresAtUtc,
            RefreshToken = refreshToken,
            RefreshTokenExpiresAtUtc = refreshExpiresAtUtc,
            User = MapToUserDto(user)
        };
    }

    private async Task<string> GenerateUniqueUsernameAsync(string email)
    {
        var prefix = email.Split('@')[0];
        var cleaned = new string(prefix.Where(c => char.IsLetterOrDigit(c) || c == '_').ToArray());
        if (cleaned.Length < 3)
        {
            cleaned = $"kiter{cleaned}";
        }
        if (cleaned.Length > 20)
        {
            cleaned = cleaned[..20];
        }

        var candidate = cleaned;
        var counter = 1;
        while (await _userManager.Users.AnyAsync(u => u.UserName == candidate))
        {
            candidate = $"{cleaned}_{counter++}";
        }

        return candidate;
    }

    private static UserDto MapToUserDto(ApplicationUser user)
    {
        return new UserDto
        {
            Id = user.Id,
            Username = user.UserName ?? string.Empty,
            Email = user.Email ?? string.Empty,
            FullName = user.FullName,
            Bio = user.Bio,
            AvatarUrl = user.AvatarUrl,
            SkillLevel = user.SkillLevel,
            HomeSpotId = user.HomeSpotId,
            HomeSpotName = user.HomeSpot?.Name,
            CreatedAtUtc = user.CreatedAtUtc
        };
    }
}
