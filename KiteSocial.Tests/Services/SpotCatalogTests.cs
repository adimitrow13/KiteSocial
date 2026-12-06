using KiteSocial.API.Data;
using KiteSocial.API.Models.Entities;
using KiteSocial.API.Services;
using KiteSocial.Tests.Common;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace KiteSocial.Tests.Services;

public class SpotCatalogTests
{
    [Fact]
    public async Task BulgarianSpotSeeder_Seeds35BulgarianAnd2RegionalSpots_Idempotently()
    {
        using var db = TestDbContextFactory.Create();

        await BulgarianSpotSeeder.SeedAsync(db);
        await BulgarianSpotSeeder.SeedAsync(db);

        var all = await db.Spots.AsNoTracking().ToListAsync();
        Assert.Equal(37, all.Count);
        Assert.Equal(35, all.Count(s => s.Country == "България"));

        var gradina = Assert.Single(all, s => s.Name == "Къмпинг Градина");
        Assert.Equal("Градина", gradina.ShortName);
        Assert.Equal("burgas", gradina.VtmisStationId);

        var kavatsi = Assert.Single(all, s => s.Name == "Каваци / Смокиня");
        Assert.Null(kavatsi.VtmisStationId);

        var pomorie = Assert.Single(all, s => s.Name == "Поморие (Косата)");
        Assert.Equal("pomorie", pomorie.VtmisStationId);

        var krapets = Assert.Single(all, s => s.Name == "Крапец / Шабла");
        Assert.Equal("shabla", krapets.VtmisStationId);
    }

    [Fact]
    public async Task SpotService_FiltersBySport_AndMapsSportsList()
    {
        using var db = TestDbContextFactory.Create();
        await BulgarianSpotSeeder.SeedAsync(db);

        var service = new SpotService(db);

        var wakeSpots = (await service.GetAllSpotsAsync(null, "България", null, "Уейк")).ToList();
        Assert.Equal(4, wakeSpots.Count);
        Assert.All(wakeSpots, s => Assert.Contains("Уейк", s.Sports));

        var surfSpots = (await service.GetAllSpotsAsync(null, "България", null, "Сърф")).ToList();
        Assert.Contains(surfSpots, s => s.Name == "Варвара / Ахтопол");

        var varvara = Assert.Single(surfSpots, s => s.Name == "Варвара / Ахтопол");
        Assert.DoesNotContain("Кайт", varvara.Sports);
        Assert.Equal(["Сърф", "SUP / Каяк"], varvara.Sports);
    }
}
