using System.Security.Claims;
using System.Text.Json;
using KiteSocial.API.DTOs.Marketplace;
using KiteSocial.API.Services.Interfaces;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace KiteSocial.API.Controllers;

[ApiController]
[Route("api/[controller]")]
public class ListingsController : ControllerBase
{
    private readonly IListingService _listingService;

    public ListingsController(IListingService listingService)
    {
        _listingService = listingService;
    }

    [HttpGet]
    public async Task<ActionResult<IEnumerable<ListingDto>>> GetListings(
        [FromQuery] string? category = null,
        [FromQuery] string? condition = null,
        [FromQuery] string? search = null,
        [FromQuery] bool onlySaved = false)
    {
        var currentUserId = GetCurrentUserId();
        var listings = await _listingService.GetListingsAsync(category, condition, search, onlySaved, currentUserId);
        return Ok(listings);
    }

    [HttpGet("{id:guid}")]
    public async Task<ActionResult<ListingDetailDto>> GetListing(Guid id)
    {
        var currentUserId = GetCurrentUserId();
        var listing = await _listingService.GetListingByIdAsync(id, currentUserId);
        if (listing == null)
        {
            return NotFound(new { Message = "Listing not found." });
        }

        return Ok(listing);
    }

    [Authorize]
    [HttpPost]
    public async Task<ActionResult<ListingDetailDto>> CreateListing([FromBody] CreateListingDto dto)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        var created = await _listingService.CreateListingAsync(dto, userId.Value);
        return CreatedAtAction(nameof(GetListing), new { id = created.Id }, created);
    }

    [Authorize]
    [HttpPut("{id:guid}/sold")]
    public async Task<ActionResult<ListingDetailDto>> ToggleSold(Guid id, [FromQuery] bool? isSold = null)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        if (!isSold.HasValue && HttpContext?.Request?.Body != null)
        {
            if (HttpContext.Request.ContentLength is > 0 ||
                HttpContext.Request.Headers.ContentType.ToString()
                    .Contains("application/json", StringComparison.OrdinalIgnoreCase))
            {
                try
                {
                    using var reader = new StreamReader(HttpContext.Request.Body, leaveOpen: true);
                    var body = await reader.ReadToEndAsync();
                    if (!string.IsNullOrWhiteSpace(body))
                    {
                        var dto = JsonSerializer.Deserialize<UpdateListingSoldDto>(
                            body,
                            new JsonSerializerOptions { PropertyNameCaseInsensitive = true });
                        isSold = dto?.IsSold;
                    }
                }
                catch (JsonException)
                {
                    return BadRequest(new { Message = "Invalid JSON payload." });
                }
            }
        }

        var (result, listing) = await _listingService.ToggleSoldAsync(id, userId.Value, isSold);
        return result switch
        {
            ListingActionResult.NotFound => NotFound(new { Message = "Listing not found." }),
            ListingActionResult.Forbidden => Forbid(),
            ListingActionResult.Success => Ok(listing),
            _ => BadRequest()
        };
    }

    [Authorize]
    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> DeleteListing(Guid id)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        var result = await _listingService.DeleteListingAsync(id, userId.Value);
        return result switch
        {
            ListingActionResult.NotFound => NotFound(new { Message = "Listing not found." }),
            ListingActionResult.Forbidden => Forbid(),
            ListingActionResult.Success => NoContent(),
            _ => BadRequest()
        };
    }

    [Authorize]
    [HttpPost("{id:guid}/save")]
    public async Task<ActionResult<SaveListingResponseDto>> ToggleSave(Guid id)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        var response = await _listingService.ToggleSaveAsync(id, userId.Value);
        if (response == null)
        {
            return NotFound(new { Message = "Listing not found." });
        }

        return Ok(response);
    }

    [Authorize]
    [HttpPost("{id:guid}/inquiries")]
    public async Task<ActionResult<InquiryDto>> CreateInquiry(Guid id, [FromBody] CreateInquiryDto dto)
    {
        if (string.IsNullOrWhiteSpace(dto.Message))
        {
            return BadRequest(new { Message = "Inquiry message is required." });
        }

        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        var inquiry = await _listingService.CreateInquiryAsync(id, dto, userId.Value);
        if (inquiry == null)
        {
            return NotFound(new { Message = "Listing not found." });
        }

        return CreatedAtAction(nameof(GetListing), new { id }, inquiry);
    }

    [Authorize]
    [HttpGet("{id:guid}/inquiries")]
    public async Task<ActionResult<IEnumerable<InquiryDto>>> GetInquiries(Guid id)
    {
        var userId = GetCurrentUserId();
        if (!userId.HasValue) return Unauthorized();

        var (result, inquiries) = await _listingService.GetInquiriesAsync(id, userId.Value);
        return result switch
        {
            ListingActionResult.NotFound => NotFound(new { Message = "Listing not found." }),
            ListingActionResult.Forbidden => Forbid(),
            ListingActionResult.Success => Ok(inquiries),
            _ => BadRequest()
        };
    }

    private Guid? GetCurrentUserId()
    {
        var userIdStr = User?.FindFirstValue(ClaimTypes.NameIdentifier)
            ?? User?.FindFirstValue("sub");
        return Guid.TryParse(userIdStr, out var userId) ? userId : null;
    }
}
