using KiteSocial.API.Services.Interfaces;

namespace KiteSocial.API.Services;

/// <summary>
/// Refreshes Bulgarian Black Sea VTMIS telemetry in the background on a 1-minute cadence.
/// </summary>
public sealed class VtmisPollingBackgroundService : BackgroundService
{
    private readonly IServiceScopeFactory _scopeFactory;
    private readonly IConfiguration _configuration;
    private readonly ILogger<VtmisPollingBackgroundService> _logger;

    public VtmisPollingBackgroundService(
        IServiceScopeFactory scopeFactory,
        IConfiguration configuration,
        ILogger<VtmisPollingBackgroundService> logger)
    {
        _scopeFactory = scopeFactory;
        _configuration = configuration;
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        var enabled = _configuration.GetValue("Wind:EnableVtmisPolling", true);
        if (!enabled)
        {
            return;
        }

        using var timer = new PeriodicTimer(TimeSpan.FromMinutes(1));

        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                var hasNext = await timer.WaitForNextTickAsync(stoppingToken);
                if (!hasNext)
                {
                    break;
                }

                await using var scope = _scopeFactory.CreateAsyncScope();
                var windService = scope.ServiceProvider.GetRequiredService<IWindService>();
                await windService.RefreshVtmisStationsAsync(stoppingToken);
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                break;
            }
            catch (Exception ex)
            {
                _logger.LogWarning(ex, "Periodic VTMIS refresh failed; will retry on next tick.");
            }
        }
    }
}
