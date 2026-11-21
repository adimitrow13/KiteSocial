using KiteSocial.API.DTOs.Media;
using KiteSocial.API.Services;
using Microsoft.Extensions.Configuration;
using Xunit;

namespace KiteSocial.Tests.Services;

public class MediaServiceTests
{
    [Theory]
    [InlineData("image/jpeg", 10L * 1024 * 1024)]
    [InlineData("image/png", 512_000)]
    [InlineData("image/webp", 1024)]
    [InlineData("video/mp4", 50L * 1024 * 1024)]
    public async Task CreatePresignedUploadAsync_ShouldSucceed_ForValidMimeAndSizes(string contentType, long sizeBytes)
    {
        var config = new ConfigurationBuilder()
            .AddInMemoryCollection(new Dictionary<string, string?>
            {
                ["Media:BaseUrl"] = "http://localhost:5067"
            })
            .Build();
        var service = new MediaService(config);

        var (response, error) = await service.CreatePresignedUploadAsync(new PresignMediaRequestDto
        {
            FileName = "session_photo.jpg",
            ContentType = contentType,
            SizeBytes = sizeBytes,
            Category = "posts"
        }, Guid.NewGuid());

        Assert.Null(error);
        Assert.NotNull(response);
        Assert.False(string.IsNullOrWhiteSpace(response.UploadUrl));
        Assert.False(string.IsNullOrWhiteSpace(response.PublicUrl));
        Assert.True(response.ExpiresAtUtc > DateTime.UtcNow);
    }

    [Fact]
    public async Task CreatePresignedUploadAsync_ShouldGenerateSigV4Url_WhenS3Configured()
    {
        var config = new ConfigurationBuilder()
            .AddInMemoryCollection(new Dictionary<string, string?>
            {
                ["Media:S3Endpoint"] = "https://r2.example.com",
                ["Media:S3Bucket"] = "pwrzone-media",
                ["Media:AccessKeyId"] = "test-access-key",
                ["Media:SecretAccessKey"] = "test-secret-key",
                ["Media:Region"] = "auto",
                ["Media:PublicBaseUrl"] = "https://cdn.pwrzone.app"
            })
            .Build();
        var service = new MediaService(config);

        var (response, error) = await service.CreatePresignedUploadAsync(new PresignMediaRequestDto
        {
            FileName = "big_air.png",
            ContentType = "image/png",
            SizeBytes = 2048,
            Category = "listings"
        }, Guid.NewGuid());

        Assert.Null(error);
        Assert.NotNull(response);
        Assert.Contains("X-Amz-Algorithm=AWS4-HMAC-SHA256", response.UploadUrl);
        Assert.Contains("X-Amz-Signature=", response.UploadUrl);
        Assert.StartsWith("https://cdn.pwrzone.app/listings/", response.PublicUrl);
    }

    [Theory]
    [InlineData("application/pdf", 1024)]
    [InlineData("image/gif", 1024)]
    [InlineData("text/plain", 500)]
    public async Task CreatePresignedUploadAsync_ShouldRejectInvalidMimeType(string contentType, long sizeBytes)
    {
        var service = new MediaService(new ConfigurationBuilder().Build());

        var (response, error) = await service.CreatePresignedUploadAsync(new PresignMediaRequestDto
        {
            FileName = "bad_file.bin",
            ContentType = contentType,
            SizeBytes = sizeBytes
        }, Guid.NewGuid());

        Assert.Null(response);
        Assert.NotNull(error);
        Assert.Contains("Unsupported content type", error);
    }

    [Theory]
    [InlineData("image/jpeg", 10L * 1024 * 1024 + 1)]
    [InlineData("image/png", 11L * 1024 * 1024)]
    [InlineData("image/webp", 15L * 1024 * 1024)]
    [InlineData("video/mp4", 50L * 1024 * 1024 + 1)]
    [InlineData("image/jpeg", 0)]
    [InlineData("image/jpeg", -5)]
    public async Task CreatePresignedUploadAsync_ShouldRejectOversizedOrEmptyFiles(string contentType, long sizeBytes)
    {
        var service = new MediaService(new ConfigurationBuilder().Build());

        var (response, error) = await service.CreatePresignedUploadAsync(new PresignMediaRequestDto
        {
            FileName = "too_big.dat",
            ContentType = contentType,
            SizeBytes = sizeBytes
        }, Guid.NewGuid());

        Assert.Null(response);
        Assert.NotNull(error);
    }
}
