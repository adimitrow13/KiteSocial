using KiteSocial.API.Services;
using KiteSocial.API.Services.Interfaces;

namespace KiteSocial.API.Infrastructure;

public static class CommunityServiceExtensions
{
    public static IServiceCollection AddCommunityServices(this IServiceCollection services)
    {
        services.AddScoped<IClubService, ClubService>();
        services.AddScoped<IChatService, ChatService>();
        services.AddScoped<IListingService, ListingService>();
        services.AddSignalR();

        return services;
    }
}
