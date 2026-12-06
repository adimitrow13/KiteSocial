using System.Net;
using KiteSocial.API.Data;
using KiteSocial.API.Models.Entities;
using KiteSocial.API.Services;
using KiteSocial.Tests.Common;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.Extensions.Logging.Abstractions;
using Xunit;

namespace KiteSocial.Tests.Services;

public class WindServiceTests
{
    private sealed class StubHttpMessageHandler(Func<HttpRequestMessage, HttpResponseMessage> handler)
        : HttpMessageHandler
    {
        protected override Task<HttpResponseMessage> SendAsync(
            HttpRequestMessage request,
            CancellationToken cancellationToken)
        {
            return Task.FromResult(handler(request));
        }
    }

    private static WindService CreateService(
        KiteSocialDbContext db,
        HttpMessageHandler? httpHandler = null)
    {
        var cache = new MemoryCache(new MemoryCacheOptions());
        var client = new HttpClient(httpHandler ?? new StubHttpMessageHandler(_ =>
            new HttpResponseMessage(HttpStatusCode.ServiceUnavailable)));
        return new WindService(db, cache, client, NullLogger<WindService>.Instance);
    }

    [Fact]
    public async Task GetVtmisStationsAsync_ReturnsAllEightBulgarianStations()
    {
        using var db = TestDbContextFactory.Create();
        var service = CreateService(db);

        var stations = await service.GetVtmisStationsAsync();

        Assert.Equal(8, stations.Count);
        var ids = stations.Select(s => s.Id).ToHashSet();
        Assert.Contains("shabla", ids);
        Assert.Contains("kaliakra", ids);
        Assert.Contains("balchik", ids);
        Assert.Contains("varna", ids);
        Assert.Contains("emine", ids);
        Assert.Contains("nesebar", ids);
        Assert.Contains("pomorie", ids);
        Assert.Contains("burgas", ids);
        Assert.All(stations, s =>
        {
            Assert.True(s.GustKts >= s.Kts);
            Assert.InRange(s.Ms, s.Kts * 0.50, s.Kts * 0.53);
        });
    }

    [Fact]
    public async Task GetVtmisStationAsync_ReturnsStationOrNull()
    {
        using var db = TestDbContextFactory.Create();
        var service = CreateService(db);

        var burgas = await service.GetVtmisStationAsync("burgas");
        var missing = await service.GetVtmisStationAsync("unknown-station");

        Assert.NotNull(burgas);
        Assert.Equal("VTMIS Бургас", burgas.Station);
        Assert.Null(missing);
    }

    [Fact]
    public async Task RefreshVtmisStationsAsync_UpdatesReadingsAndPreservesPhysicalBounds()
    {
        using var db = TestDbContextFactory.Create();
        var service = CreateService(db);

        var before = await service.GetVtmisStationsAsync();
        var after = await service.RefreshVtmisStationsAsync();

        Assert.Equal(8, after.Count);
        Assert.NotEqual(before[0].Kts, after[0].Kts);
        Assert.All(after, s =>
        {
            Assert.InRange(s.Kts, 8.0, 42.0);
            Assert.True(s.GustKts >= s.Kts);
            Assert.InRange(s.FlowDeg, 0, 359);
            Assert.InRange(s.HeadingDeg, 0, 359);
        });
    }

    [Fact]
    public async Task GetSpotForecastAsync_ReturnsNull_WhenSpotDoesNotExist()
    {
        using var db = TestDbContextFactory.Create();
        var service = CreateService(db);

        var forecast = await service.GetSpotForecastAsync(Guid.NewGuid());

        Assert.Null(forecast);
    }

    [Fact]
    public async Task GetSpotForecastAsync_ReturnsThreeDaysSixSlotsAndCoastalVtmis()
    {
        using var db = TestDbContextFactory.Create();
        var gradina = new Spot
        {
            Name = "Къмпинг Градина",
            Country = "България",
            Region = "Черноморец",
            Latitude = 42.41,
            Longitude = 27.64,
            WaterType = WaterType.Flat,
            BestWindDirections = "NE, E, SE"
        };
        db.Spots.Add(gradina);
        await db.SaveChangesAsync();

        var service = CreateService(db);
        var forecast = await service.GetSpotForecastAsync(gradina.Id);

        Assert.NotNull(forecast);
        Assert.Equal(gradina.Id, forecast.SpotId);
        Assert.NotNull(forecast.LiveStation);
        Assert.Equal("burgas", forecast.LiveStation.Id);
        Assert.Equal(3, forecast.Days.Count);
        Assert.All(forecast.Days, day => Assert.Equal(6, day.Slots.Count));
    }

    [Fact]
    public async Task GetSpotForecastAsync_ParsesOpenMeteoResponse_WhenAvailable()
    {
        using var db = TestDbContextFactory.Create();
        var krapets = new Spot
        {
            Name = "Крапец / Шабла",
            Country = "България",
            Region = "Добрич",
            Latitude = 43.65,
            Longitude = 28.57,
            WaterType = WaterType.Waves,
            BestWindDirections = "N, NE, E"
        };
        db.Spots.Add(krapets);
        await db.SaveChangesAsync();

        const string json = """
            {
              "hourly": {
                "time": [
                  "2026-12-06T09:00", "2026-12-06T11:00", "2026-12-06T13:00",
                  "2026-12-06T15:00", "2026-12-06T17:00", "2026-12-06T19:00"
                ],
                "wind_speed_10m": [17.2, 20.1, 22.4, 24.0, 21.0, 16.0],
                "wind_gusts_10m": [21.0, 24.2, 27.1, 29.0, 25.0, 20.0],
                "wind_direction_10m": [45.0, 45.0, 45.0, 45.0, 67.5, 67.5],
                "temperature_2m": [19.0, 21.0, 22.0, 23.0, 21.0, 19.0]
              }
            }
            """;

        var handler = new StubHttpMessageHandler(_ => new HttpResponseMessage(HttpStatusCode.OK)
        {
            Content = new StringContent(json, System.Text.Encoding.UTF8, "application/json")
        });

        var service = CreateService(db, handler);
        var forecast = await service.GetSpotForecastAsync(krapets.Id);

        Assert.NotNull(forecast);
        Assert.Equal("Open-Meteo ICON-EU", forecast.Source);
        Assert.Single(forecast.Days);
        Assert.Equal(6, forecast.Days[0].Slots.Count);
        Assert.Equal(22, forecast.Days[0].Slots[2].Kts);
        Assert.Equal("NE", forecast.Days[0].Slots[2].Direction);
    }
}
