using System.Security.Cryptography;
using System.Text;
using KiteSocial.API.DTOs.Media;
using KiteSocial.API.Services.Interfaces;

namespace KiteSocial.API.Services;

public class MediaService : IMediaService
{
    private const long MaxImageBytes = 10L * 1024 * 1024; // 10 MB
    private const long MaxVideoBytes = 50L * 1024 * 1024; // 50 MB

    private static readonly Dictionary<string, long> AllowedMimeLimits = new(StringComparer.OrdinalIgnoreCase)
    {
        ["image/jpeg"] = MaxImageBytes,
        ["image/png"] = MaxImageBytes,
        ["image/webp"] = MaxImageBytes,
        ["video/mp4"] = MaxVideoBytes
    };

    private readonly IConfiguration _config;

    public MediaService(IConfiguration config)
    {
        _config = config;
    }

    public Task<(PresignMediaResponseDto? Response, string? ErrorMessage)> CreatePresignedUploadAsync(
        PresignMediaRequestDto dto,
        Guid userId)
    {
        var contentType = dto.ContentType?.Trim().ToLowerInvariant() ?? string.Empty;
        if (!AllowedMimeLimits.TryGetValue(contentType, out var maxBytes))
        {
            return Task.FromResult<(PresignMediaResponseDto?, string?)>((
                null,
                "Unsupported content type. Allowed MIME types: image/jpeg, image/png, image/webp (max 10MB), video/mp4 (max 50MB)."));
        }

        if (dto.SizeBytes <= 0)
        {
            return Task.FromResult<(PresignMediaResponseDto?, string?)>((
                null,
                "File size must be greater than 0 bytes."));
        }

        if (dto.SizeBytes > maxBytes)
        {
            var maxMb = maxBytes / (1024 * 1024);
            return Task.FromResult<(PresignMediaResponseDto?, string?)>((
                null,
                $"File size exceeds the maximum allowed limit of {maxMb}MB for {contentType}."));
        }

        var safeCategory = SanitizeSegment(dto.Category, "posts");
        var safeFileName = SanitizeFileName(dto.FileName, contentType);
        var objectKey = $"{safeCategory}/{userId}/{Guid.NewGuid():N}_{safeFileName}";
        var expiresAtUtc = DateTime.UtcNow.AddMinutes(15);

        var endpoint = GetSetting("S3_ENDPOINT", "R2_ENDPOINT", "Media:S3Endpoint");
        var bucket = GetSetting("S3_BUCKET", "R2_BUCKET", "Media:S3Bucket");
        var accessKey = GetSetting("S3_ACCESS_KEY_ID", "R2_ACCESS_KEY_ID", "Media:AccessKeyId");
        var secretKey = GetSetting("S3_SECRET_ACCESS_KEY", "R2_SECRET_ACCESS_KEY", "Media:SecretAccessKey");
        var region = GetSetting("S3_REGION", "R2_REGION", "Media:Region") ?? "auto";
        var publicBaseUrl = GetSetting("MEDIA_PUBLIC_BASE_URL", "R2_PUBLIC_URL", "Media:PublicBaseUrl");

        if (!string.IsNullOrWhiteSpace(endpoint) && !string.IsNullOrWhiteSpace(bucket))
        {
            var normalizedEndpoint = endpoint.TrimEnd('/');
            var publicUrl = !string.IsNullOrWhiteSpace(publicBaseUrl)
                ? $"{publicBaseUrl.TrimEnd('/')}/{objectKey}"
                : $"{normalizedEndpoint}/{bucket}/{objectKey}";

            string uploadUrl;
            if (!string.IsNullOrWhiteSpace(accessKey) && !string.IsNullOrWhiteSpace(secretKey))
            {
                uploadUrl = BuildSigV4PresignedPutUrl(
                    normalizedEndpoint,
                    bucket,
                    objectKey,
                    region,
                    accessKey,
                    secretKey,
                    TimeSpan.FromMinutes(15));
            }
            else
            {
                var expUnix = new DateTimeOffset(expiresAtUtc).ToUnixTimeSeconds();
                uploadUrl = $"{normalizedEndpoint}/{bucket}/{objectKey}?expires={expUnix}";
            }

            return Task.FromResult<(PresignMediaResponseDto?, string?)>((
                new PresignMediaResponseDto
                {
                    UploadUrl = uploadUrl,
                    PublicUrl = publicUrl,
                    ExpiresAtUtc = expiresAtUtc
                },
                null));
        }

        var localBaseUrl = (GetSetting("MEDIA_LOCAL_BASE_URL", null, "Media:BaseUrl")
            ?? publicBaseUrl
            ?? "http://localhost:5067").TrimEnd('/');
        var expiresUnix = new DateTimeOffset(expiresAtUtc).ToUnixTimeSeconds();

        var response = new PresignMediaResponseDto
        {
            UploadUrl = $"{localBaseUrl}/api/media/dev-upload/{objectKey}?expires={expiresUnix}",
            PublicUrl = $"{localBaseUrl}/uploads/{objectKey}",
            ExpiresAtUtc = expiresAtUtc
        };

        return Task.FromResult<(PresignMediaResponseDto?, string?)>((response, null));
    }

    private string? GetSetting(string envPrimary, string? envSecondary, string configKey)
    {
        var value = Environment.GetEnvironmentVariable(envPrimary);
        if (!string.IsNullOrWhiteSpace(value)) return value;

        if (!string.IsNullOrWhiteSpace(envSecondary))
        {
            value = Environment.GetEnvironmentVariable(envSecondary);
            if (!string.IsNullOrWhiteSpace(value)) return value;
        }

        value = _config[configKey];
        return string.IsNullOrWhiteSpace(value) ? null : value;
    }

    private static string SanitizeSegment(string? input, string fallback)
    {
        if (string.IsNullOrWhiteSpace(input)) return fallback;
        var cleaned = new string(input.Trim().ToLowerInvariant()
            .Where(c => char.IsLetterOrDigit(c) || c == '-' || c == '_')
            .ToArray());
        return string.IsNullOrEmpty(cleaned) ? fallback : cleaned;
    }

    private static string SanitizeFileName(string? fileName, string contentType)
    {
        var baseName = Path.GetFileName(fileName ?? string.Empty).Trim();
        var cleaned = new string(baseName
            .Where(c => char.IsLetterOrDigit(c) || c == '.' || c == '-' || c == '_')
            .ToArray());

        if (string.IsNullOrWhiteSpace(cleaned) || string.IsNullOrEmpty(cleaned.Trim('.')))
        {
            var ext = contentType switch
            {
                "image/jpeg" => ".jpg",
                "image/png" => ".png",
                "image/webp" => ".webp",
                "video/mp4" => ".mp4",
                _ => ".bin"
            };
            return $"upload{ext}";
        }

        return cleaned;
    }

    private static string BuildSigV4PresignedPutUrl(
        string endpoint,
        string bucket,
        string objectKey,
        string region,
        string accessKey,
        string secretKey,
        TimeSpan ttl)
    {
        var uri = new Uri(endpoint);
        var host = uri.IsDefaultPort ? uri.Host : $"{uri.Host}:{uri.Port}";
        var now = DateTime.UtcNow;
        var dateStamp = now.ToString("yyyyMMdd");
        var amzDate = now.ToString("yyyyMMddTHHmmssZ");
        var credentialScope = $"{dateStamp}/{region}/s3/aws4_request";
        var encodedPath = $"/{Uri.EscapeDataString(bucket)}/{string.Join("/", objectKey.Split('/').Select(Uri.EscapeDataString))}";

        var queryParams = new SortedDictionary<string, string>(StringComparer.Ordinal)
        {
            ["X-Amz-Algorithm"] = "AWS4-HMAC-SHA256",
            ["X-Amz-Credential"] = $"{accessKey}/{credentialScope}",
            ["X-Amz-Date"] = amzDate,
            ["X-Amz-Expires"] = ((int)ttl.TotalSeconds).ToString(),
            ["X-Amz-SignedHeaders"] = "host"
        };

        var canonicalQuery = string.Join("&", queryParams.Select(kvp =>
            $"{Uri.EscapeDataString(kvp.Key)}={Uri.EscapeDataString(kvp.Value)}"));

        var canonicalRequest = $"PUT\n{encodedPath}\n{canonicalQuery}\nhost:{host}\n\nhost\nUNSIGNED-PAYLOAD";
        var canonicalHash = Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(canonicalRequest))).ToLowerInvariant();
        var stringToSign = $"AWS4-HMAC-SHA256\n{amzDate}\n{credentialScope}\n{canonicalHash}";

        var kDate = HmacSha256(Encoding.UTF8.GetBytes($"AWS4{secretKey}"), dateStamp);
        var kRegion = HmacSha256(kDate, region);
        var kService = HmacSha256(kRegion, "s3");
        var kSigning = HmacSha256(kService, "aws4_request");
        var signature = Convert.ToHexString(HmacSha256(kSigning, stringToSign)).ToLowerInvariant();

        return $"{uri.Scheme}://{host}{encodedPath}?{canonicalQuery}&X-Amz-Signature={signature}";
    }

    private static byte[] HmacSha256(byte[] key, string data)
    {
        using var hmac = new HMACSHA256(key);
        return hmac.ComputeHash(Encoding.UTF8.GetBytes(data));
    }
}
