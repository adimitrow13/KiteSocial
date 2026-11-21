using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using KiteSocial.API.Data;
using KiteSocial.API.DTOs.Auth;
using KiteSocial.API.Models.Entities;
using KiteSocial.API.Services;
using KiteSocial.API.Services.Interfaces;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.FileProviders;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging.Abstractions;
using Moq;
using Xunit;

namespace KiteSocial.Tests.Services;

public class AuthServiceTests
{
    private sealed class TestHostEnvironment : IHostEnvironment
    {
        public string EnvironmentName { get; set; } = Environments.Development;
        public string ApplicationName { get; set; } = "KiteSocial.Tests";
        public string ContentRootPath { get; set; } = AppContext.BaseDirectory;
        public IFileProvider ContentRootFileProvider { get; set; } = new NullFileProvider();
    }

    private static (
        AuthService Service,
        KiteSocialDbContext Db,
        UserManager<ApplicationUser> UserManager,
        TokenService TokenService,
        Mock<IExternalAuthVerifier> ExternalVerifierMock,
        ServiceProvider Provider) CreateSut(string? envName = null)
    {
        var config = new ConfigurationBuilder()
            .AddInMemoryCollection(new Dictionary<string, string?>
            {
                ["Jwt:Key"] = "TestSuperSecretKeyForJwtAuthentication_2026_AtLeast32Bytes!",
                ["Jwt:Issuer"] = "KiteSocial.API",
                ["Jwt:Audience"] = "KiteSocial.Client",
                ["Jwt:ExpireMinutes"] = "15",
                ["Jwt:RefreshTokenExpireDays"] = "30"
            })
            .Build();

        var services = new ServiceCollection();
        var dbName = Guid.NewGuid().ToString();

        services.AddSingleton<IConfiguration>(config);
        services.AddLogging();
        services.AddHttpContextAccessor();
        services.AddDbContext<KiteSocialDbContext>(opt => opt.UseInMemoryDatabase(dbName));
        services.AddIdentity<ApplicationUser, IdentityRole<Guid>>(options =>
            {
                options.Password.RequireDigit = true;
                options.Password.RequireLowercase = true;
                options.Password.RequireUppercase = false;
                options.Password.RequireNonAlphanumeric = false;
                options.Password.RequiredLength = 6;
                options.User.RequireUniqueEmail = true;
                options.Lockout.AllowedForNewUsers = true;
                options.Lockout.MaxFailedAccessAttempts = 5;
                options.Lockout.DefaultLockoutTimeSpan = TimeSpan.FromMinutes(15);
            })
            .AddEntityFrameworkStores<KiteSocialDbContext>()
            .AddDefaultTokenProviders();

        var provider = services.BuildServiceProvider();
        var db = provider.GetRequiredService<KiteSocialDbContext>();
        var userManager = provider.GetRequiredService<UserManager<ApplicationUser>>();
        var signInManager = provider.GetRequiredService<SignInManager<ApplicationUser>>();
        var tokenService = new TokenService(config);
        var externalVerifierMock = new Mock<IExternalAuthVerifier>();
        var hostEnv = new TestHostEnvironment
        {
            EnvironmentName = envName ?? Environments.Development
        };

        var authService = new AuthService(
            userManager,
            signInManager,
            tokenService,
            db,
            externalVerifierMock.Object,
            hostEnv,
            NullLogger<AuthService>.Instance);

        return (authService, db, userManager, tokenService, externalVerifierMock, provider);
    }

    [Fact]
    public async Task RegisterAsync_ShouldReturnAccessAndHashedRefreshToken_WhenValid()
    {
        var (service, db, _, tokenService, _, provider) = CreateSut();
        await using var _ = provider;

        var result = await service.RegisterAsync(new RegisterDto
        {
            Username = "kiter1",
            Email = "kiter1@example.com",
            Password = "Password1",
            FullName = "Kiter One",
            SkillLevel = SkillLevel.Intermediate
        });

        Assert.Equal(AuthOperationStatus.Success, result.Status);
        Assert.NotNull(result.Data);
        Assert.False(string.IsNullOrWhiteSpace(result.Data.Token));
        Assert.False(string.IsNullOrWhiteSpace(result.Data.RefreshToken));
        Assert.True(result.Data.ExpiresAtUtc > DateTime.UtcNow);
        Assert.True(result.Data.RefreshTokenExpiresAtUtc > DateTime.UtcNow.AddDays(1));
        Assert.Equal("kiter1", result.Data.User.Username);

        var expectedHash = tokenService.HashToken(result.Data.RefreshToken);
        var stored = await db.RefreshTokens.SingleAsync();
        Assert.Equal(expectedHash, stored.TokenHash);
        Assert.NotEqual(result.Data.RefreshToken, stored.TokenHash);
        Assert.Null(stored.RevokedAtUtc);
    }

    [Fact]
    public async Task LoginAsync_ShouldReturnRefreshToken_AndLockOutAfterMaxFailedAttempts()
    {
        var (service, _, _, _, _, provider) = CreateSut();
        await using var _ = provider;

        await service.RegisterAsync(new RegisterDto
        {
            Username = "kiter2",
            Email = "kiter2@example.com",
            Password = "Password1",
            FullName = "Kiter Two"
        });

        var okLogin = await service.LoginAsync(new LoginDto
        {
            UsernameOrEmail = "kiter2@example.com",
            Password = "Password1"
        });
        Assert.Equal(AuthOperationStatus.Success, okLogin.Status);
        Assert.NotNull(okLogin.Data);
        Assert.False(string.IsNullOrWhiteSpace(okLogin.Data.RefreshToken));

        for (var i = 0; i < 4; i++)
        {
            var bad = await service.LoginAsync(new LoginDto
            {
                UsernameOrEmail = "kiter2",
                Password = "WrongPassword1"
            });
            Assert.Equal(AuthOperationStatus.Unauthorized, bad.Status);
        }

        var locked = await service.LoginAsync(new LoginDto
        {
            UsernameOrEmail = "kiter2",
            Password = "WrongPassword1"
        });
        Assert.Equal(AuthOperationStatus.LockedOut, locked.Status);
    }

    [Fact]
    public async Task RefreshAsync_ShouldRotateToken_AndDetectReuseRevokingEntireFamily()
    {
        var (service, db, _, tokenService, _, provider) = CreateSut();
        await using var _ = provider;

        var reg = await service.RegisterAsync(new RegisterDto
        {
            Username = "rotator",
            Email = "rotator@example.com",
            Password = "Password1",
            FullName = "Rotator"
        });
        var originalRefresh = reg.Data!.RefreshToken;
        var originalHash = tokenService.HashToken(originalRefresh);

        // Separate session / independent family should stay untouched on reuse in family 1
        var secondLogin = await service.LoginAsync(new LoginDto
        {
            UsernameOrEmail = "rotator",
            Password = "Password1"
        });
        var secondFamilyRefresh = secondLogin.Data!.RefreshToken;

        // Rotate original refresh token -> produces rotatedRefresh in family 1
        var rotated = await service.RefreshAsync(new RefreshTokenDto { RefreshToken = originalRefresh });
        Assert.Equal(AuthOperationStatus.Success, rotated.Status);
        Assert.NotNull(rotated.Data);
        Assert.NotEqual(originalRefresh, rotated.Data.RefreshToken);

        var rotatedHash = tokenService.HashToken(rotated.Data.RefreshToken);
        var oldEntity = await db.RefreshTokens.SingleAsync(rt => rt.TokenHash == originalHash);
        var newEntity = await db.RefreshTokens.SingleAsync(rt => rt.TokenHash == rotatedHash);
        Assert.NotNull(oldEntity.RevokedAtUtc);
        Assert.Equal(rotatedHash, oldEntity.ReplacedByTokenHash);
        Assert.Equal(oldEntity.FamilyId, newEntity.FamilyId);
        Assert.Null(newEntity.RevokedAtUtc);

        // Replay originalRefresh -> triggers REUSE DETECTION revoking active tokens in family 1
        var reuseAttempt = await service.RefreshAsync(new RefreshTokenDto { RefreshToken = originalRefresh });
        Assert.Equal(AuthOperationStatus.Unauthorized, reuseAttempt.Status);

        await db.Entry(newEntity).ReloadAsync();
        Assert.NotNull(newEntity.RevokedAtUtc);
        Assert.Equal("Refresh token reuse detected", newEntity.RevokedReason);

        // Child token from compromised family must now fail
        var childAttempt = await service.RefreshAsync(new RefreshTokenDto { RefreshToken = rotated.Data.RefreshToken });
        Assert.Equal(AuthOperationStatus.Unauthorized, childAttempt.Status);

        // Independent family token remains valid
        var otherFamilyAttempt = await service.RefreshAsync(new RefreshTokenDto { RefreshToken = secondFamilyRefresh });
        Assert.Equal(AuthOperationStatus.Success, otherFamilyAttempt.Status);
    }

    [Fact]
    public async Task RevokeAsync_ShouldRevokeToken_AndRejectSubsequentRefresh()
    {
        var (service, db, _, tokenService, _, provider) = CreateSut();
        await using var _ = provider;

        var reg = await service.RegisterAsync(new RegisterDto
        {
            Username = "revoker",
            Email = "revoker@example.com",
            Password = "Password1",
            FullName = "Revoker"
        });
        var refresh = reg.Data!.RefreshToken;

        var revokeResult = await service.RevokeAsync(new RevokeTokenDto { RefreshToken = refresh });
        Assert.Equal(AuthOperationStatus.Success, revokeResult.Status);

        var stored = await db.RefreshTokens.SingleAsync(rt => rt.TokenHash == tokenService.HashToken(refresh));
        Assert.NotNull(stored.RevokedAtUtc);

        var afterRevoke = await service.RefreshAsync(new RefreshTokenDto { RefreshToken = refresh });
        Assert.Equal(AuthOperationStatus.Unauthorized, afterRevoke.Status);
    }

    [Fact]
    public async Task ForgotAndResetPasswordAsync_ShouldNotLeakUserExistence_AndResetPasswordRevokingTokens()
    {
        var (service, db, userManager, _, _, provider) = CreateSut();
        await using var _ = provider;

        await service.RegisterAsync(new RegisterDto
        {
            Username = "resetter",
            Email = "resetter@example.com",
            Password = "Password1",
            FullName = "Resetter"
        });
        var user = await userManager.FindByEmailAsync("resetter@example.com");
        Assert.NotNull(user);

        var missingForgot = await service.ForgotPasswordAsync(new ForgotPasswordDto { Email = "nobody@example.com" });
        var existingForgot = await service.ForgotPasswordAsync(new ForgotPasswordDto { Email = "resetter@example.com" });
        Assert.Equal(AuthOperationStatus.Success, missingForgot.Status);
        Assert.Equal(AuthOperationStatus.Success, existingForgot.Status);
        Assert.Equal(missingForgot.Data!.Message, existingForgot.Data!.Message);

        var resetToken = await userManager.GeneratePasswordResetTokenAsync(user);
        var resetResult = await service.ResetPasswordAsync(new ResetPasswordDto
        {
            Email = "resetter@example.com",
            Token = resetToken,
            NewPassword = "NewPassword9"
        });
        Assert.Equal(AuthOperationStatus.Success, resetResult.Status);

        var activeTokens = await db.RefreshTokens.Where(rt => rt.UserId == user.Id && rt.RevokedAtUtc == null).ToListAsync();
        Assert.Empty(activeTokens);

        var oldLogin = await service.LoginAsync(new LoginDto { UsernameOrEmail = "resetter", Password = "Password1" });
        var newLogin = await service.LoginAsync(new LoginDto { UsernameOrEmail = "resetter", Password = "NewPassword9" });
        Assert.Equal(AuthOperationStatus.Unauthorized, oldLogin.Status);
        Assert.Equal(AuthOperationStatus.Success, newLogin.Status);
    }

    [Fact]
    public async Task ExternalLoginAsync_ShouldReturnNotConfigured_WhenProviderUnconfigured()
    {
        var (service, _, _, _, verifierMock, provider) = CreateSut();
        await using var _ = provider;

        verifierMock
            .Setup(v => v.VerifyAsync("google", "dummy-id-token", null, It.IsAny<CancellationToken>()))
            .ReturnsAsync(new ExternalAuthVerifyResult(
                ExternalAuthVerifyStatus.NotConfigured,
                ErrorMessage: "Set GOOGLE_CLIENT_ID / APPLE_CLIENT_ID to enable."));

        var result = await service.ExternalLoginAsync("google", new ExternalLoginDto { IdToken = "dummy-id-token" });

        Assert.Equal(AuthOperationStatus.NotConfigured, result.Status);
    }

    [Fact]
    public async Task ExternalLoginAsync_ShouldProvisionAndReuseUser_WhenConfiguredVerifierSucceeds()
    {
        var (service, db, userManager, _, verifierMock, provider) = CreateSut();
        await using var _ = provider;

        verifierMock
            .Setup(v => v.VerifyAsync("apple", "valid-apple-jwt", "Alex Rider", It.IsAny<CancellationToken>()))
            .ReturnsAsync(new ExternalAuthVerifyResult(
                ExternalAuthVerifyStatus.Success,
                new ExternalAuthUserInfo("apple", "apple-sub-123", "alex.rider@example.com", "Alex Rider")));

        var first = await service.ExternalLoginAsync("apple", new ExternalLoginDto
        {
            IdToken = "valid-apple-jwt",
            FullName = "Alex Rider"
        });

        Assert.Equal(AuthOperationStatus.Success, first.Status);
        Assert.NotNull(first.Data);
        Assert.Equal("alex.rider@example.com", first.Data.User.Email);
        Assert.Equal("Alex Rider", first.Data.User.FullName);
        Assert.False(string.IsNullOrWhiteSpace(first.Data.RefreshToken));

        var second = await service.ExternalLoginAsync("apple", new ExternalLoginDto
        {
            IdToken = "valid-apple-jwt",
            FullName = "Alex Rider"
        });

        Assert.Equal(AuthOperationStatus.Success, second.Status);
        Assert.Equal(first.Data.User.Id, second.Data!.User.Id);
        Assert.Equal(1, await userManager.Users.CountAsync());
        Assert.Equal(2, await db.RefreshTokens.CountAsync());
    }

    [Fact]
    public async Task ConfiguredExternalAuthVerifier_ShouldRespectConfigurationPresenceAndTokenClaims()
    {
        var unconfigured = new ConfiguredExternalAuthVerifier(
            new ConfigurationBuilder().Build(),
            NullLogger<ConfiguredExternalAuthVerifier>.Instance);

        if (string.IsNullOrWhiteSpace(Environment.GetEnvironmentVariable("GOOGLE_CLIENT_ID")))
        {
            var resUnconfigured = await unconfigured.VerifyAsync("google", "token", null);
            Assert.Equal(ExternalAuthVerifyStatus.NotConfigured, resUnconfigured.Status);
        }

        var configured = new ConfiguredExternalAuthVerifier(
            new ConfigurationBuilder()
                .AddInMemoryCollection(new Dictionary<string, string?>
                {
                    ["Authentication:Google:ClientId"] = "test-google-client-id"
                })
                .Build(),
            NullLogger<ConfiguredExternalAuthVerifier>.Instance);

        var jwt = new JwtSecurityToken(
            issuer: "https://accounts.google.com",
            audience: "test-google-client-id",
            claims: new[]
            {
                new Claim("sub", "google-sub-42"),
                new Claim("email", "google.kiter@example.com"),
                new Claim("name", "Google Kiter")
            },
            expires: DateTime.UtcNow.AddMinutes(10));
        var rawToken = new JwtSecurityTokenHandler().WriteToken(jwt);

        var resConfigured = await configured.VerifyAsync("google", rawToken, null);
        Assert.Equal(ExternalAuthVerifyStatus.Success, resConfigured.Status);
        Assert.NotNull(resConfigured.UserInfo);
        Assert.Equal("google-sub-42", resConfigured.UserInfo.Subject);
        Assert.Equal("google.kiter@example.com", resConfigured.UserInfo.Email);
    }
}
