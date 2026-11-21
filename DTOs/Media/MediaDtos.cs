using System.ComponentModel.DataAnnotations;

namespace KiteSocial.API.DTOs.Media;

public class PresignMediaRequestDto
{
    [Required]
    [MaxLength(255)]
    public string FileName { get; set; } = string.Empty;

    [Required]
    [MaxLength(100)]
    public string ContentType { get; set; } = string.Empty;

    [Range(1, long.MaxValue, ErrorMessage = "File size must be greater than 0 bytes.")]
    public long SizeBytes { get; set; }

    [MaxLength(50)]
    public string Category { get; set; } = "posts";
}

public class PresignMediaResponseDto
{
    public string UploadUrl { get; set; } = string.Empty;
    public string PublicUrl { get; set; } = string.Empty;
    public DateTime ExpiresAtUtc { get; set; }
}
