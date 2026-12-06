using KiteSocial.API.Controllers;
using KiteSocial.API.DTOs.Wind;
using KiteSocial.API.Services.Interfaces;
using Microsoft.AspNetCore.Mvc;
using Moq;
using Xunit;

namespace KiteSocial.Tests.Controllers;

public class WindControllerTests
{
    [Fact]
    public async Task GetVtmisStations_ReturnsOkWithList()
    {
        var mockService = new Mock<IWindService>();
        mockService
            .Setup(s => s.GetVtmisStationsAsync(It.IsAny<CancellationToken>()))
            .ReturnsAsync(new List<VtmisStationDto>
            {
                new() { Id = "burgas", Station = "VTMIS Бургас", Kts = 24.6, Ms = 12.6, GustKts = 28.4, Direction = "NE" }
            });

        var controller = new WindController(mockService.Object);
        var result = await controller.GetVtmisStations(CancellationToken.None);

        var ok = Assert.IsType<OkObjectResult>(result.Result);
        var items = Assert.IsAssignableFrom<IReadOnlyList<VtmisStationDto>>(ok.Value);
        Assert.Single(items);
        Assert.Equal("burgas", items[0].Id);
    }

    [Fact]
    public async Task GetVtmisStation_ReturnsNotFound_WhenMissing()
    {
        var mockService = new Mock<IWindService>();
        mockService
            .Setup(s => s.GetVtmisStationAsync("missing", It.IsAny<CancellationToken>()))
            .ReturnsAsync((VtmisStationDto?)null);

        var controller = new WindController(mockService.Object);
        var result = await controller.GetVtmisStation("missing", CancellationToken.None);

        Assert.IsType<NotFoundObjectResult>(result.Result);
    }

    [Fact]
    public async Task RefreshVtmisStations_ReturnsOkWithRefreshedStations()
    {
        var mockService = new Mock<IWindService>();
        mockService
            .Setup(s => s.RefreshVtmisStationsAsync(It.IsAny<CancellationToken>()))
            .ReturnsAsync(new List<VtmisStationDto>
            {
                new() { Id = "pomorie", Station = "VTMIS Поморие", Kts = 24.0 }
            });

        var controller = new WindController(mockService.Object);
        var result = await controller.RefreshVtmisStations(CancellationToken.None);

        var ok = Assert.IsType<OkObjectResult>(result.Result);
        var items = Assert.IsAssignableFrom<IReadOnlyList<VtmisStationDto>>(ok.Value);
        Assert.Single(items);
    }

    [Fact]
    public async Task GetSpotForecast_ReturnsNotFound_WhenSpotDoesNotExist()
    {
        var spotId = Guid.NewGuid();
        var mockService = new Mock<IWindService>();
        mockService
            .Setup(s => s.GetSpotForecastAsync(spotId, It.IsAny<CancellationToken>()))
            .ReturnsAsync((SpotForecastDto?)null);

        var controller = new WindController(mockService.Object);
        var result = await controller.GetSpotForecast(spotId, CancellationToken.None);

        Assert.IsType<NotFoundObjectResult>(result.Result);
    }

    [Fact]
    public async Task GetSpotForecast_ReturnsOk_WhenSpotExists()
    {
        var spotId = Guid.NewGuid();
        var mockService = new Mock<IWindService>();
        mockService
            .Setup(s => s.GetSpotForecastAsync(spotId, It.IsAny<CancellationToken>()))
            .ReturnsAsync(new SpotForecastDto
            {
                SpotId = spotId,
                WaterTempC = "19°",
                Days = [new DailyForecastDto { Label = "Днес", Slots = [] }]
            });

        var controller = new WindController(mockService.Object);
        var result = await controller.GetSpotForecast(spotId, CancellationToken.None);

        var ok = Assert.IsType<OkObjectResult>(result.Result);
        var dto = Assert.IsType<SpotForecastDto>(ok.Value);
        Assert.Equal(spotId, dto.SpotId);
    }
}
