using KiteSocial.API.Services;
using KiteSocial.API.Services.Interfaces;
using Microsoft.Extensions.DependencyInjection.Extensions;

namespace KiteSocial.API.Infrastructure;

public static class CorePlatformServiceExtensions
{
    public static IServiceCollection AddCorePlatformServices(this IServiceCollection services)
    {
        services.TryAddScoped<ITokenService, TokenService>();
        services.TryAddScoped<IExternalAuthVerifier, ConfiguredExternalAuthVerifier>();
        services.TryAddScoped<IAuthService, AuthService>();
        services.TryAddScoped<IUserService, UserService>();
        services.TryAddScoped<IPostService, PostService>();
        services.TryAddScoped<IMediaService, MediaService>();
        services.TryAddScoped<INotificationService, NotificationService>();
        services.TryAddScoped<ISpotService, SpotService>();
        services.TryAddScoped<ISessionService, SessionService>();

        return services;
    }
}
