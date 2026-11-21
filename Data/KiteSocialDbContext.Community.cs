using System.Text.Json;
using KiteSocial.API.Models.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.ChangeTracking;
using Microsoft.EntityFrameworkCore.Storage.ValueConversion;

namespace KiteSocial.API.Data;

public partial class KiteSocialDbContext
{
    public DbSet<SpotClub> SpotClubs => Set<SpotClub>();
    public DbSet<ClubMembership> ClubMemberships => Set<ClubMembership>();
    public DbSet<ClubAnnouncement> ClubAnnouncements => Set<ClubAnnouncement>();
    public DbSet<ChatMessage> ChatMessages => Set<ChatMessage>();
    public DbSet<MarketplaceListing> MarketplaceListings => Set<MarketplaceListing>();
    public DbSet<SavedListing> SavedListings => Set<SavedListing>();
    public DbSet<ListingInquiry> ListingInquiries => Set<ListingInquiry>();

    partial void OnModelCreatingCommunity(ModelBuilder builder)
    {
        var stringListConverter = new ValueConverter<List<string>, string>(
            v => JsonSerializer.Serialize(v, (JsonSerializerOptions?)null),
            v => string.IsNullOrWhiteSpace(v)
                ? new List<string>()
                : JsonSerializer.Deserialize<List<string>>(v, (JsonSerializerOptions?)null) ?? new List<string>());

        var stringListComparer = new ValueComparer<List<string>>(
            (c1, c2) => (c1 ?? new List<string>()).SequenceEqual(c2 ?? new List<string>()),
            c => (c ?? new List<string>()).Aggregate(0, (a, v) => HashCode.Combine(a, v.GetHashCode())),
            c => (c ?? new List<string>()).ToList());

        builder.Entity<SpotClub>(b =>
        {
            b.HasIndex(c => c.SpotId).IsUnique();
            b.HasIndex(c => c.InviteCode).IsUnique();

            b.Property(c => c.Name).IsRequired().HasMaxLength(150);
            b.Property(c => c.Description).HasMaxLength(1500);
            b.Property(c => c.ContactInfo).HasMaxLength(300);
            b.Property(c => c.InviteCode).IsRequired().HasMaxLength(32);

            b.HasOne(c => c.Spot)
                .WithMany()
                .HasForeignKey(c => c.SpotId)
                .OnDelete(DeleteBehavior.Cascade);

            b.HasOne(c => c.CreatedBy)
                .WithMany()
                .HasForeignKey(c => c.CreatedById)
                .OnDelete(DeleteBehavior.Restrict);
        });

        builder.Entity<ClubMembership>(b =>
        {
            b.HasIndex(m => new { m.ClubId, m.UserId }).IsUnique();

            b.HasOne(m => m.Club)
                .WithMany(c => c.Memberships)
                .HasForeignKey(m => m.ClubId)
                .OnDelete(DeleteBehavior.Cascade);

            b.HasOne(m => m.User)
                .WithMany()
                .HasForeignKey(m => m.UserId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        builder.Entity<ClubAnnouncement>(b =>
        {
            b.HasIndex(a => new { a.ClubId, a.CreatedAtUtc });
            b.Property(a => a.Content).IsRequired().HasMaxLength(2000);

            b.HasOne(a => a.Club)
                .WithMany(c => c.Announcements)
                .HasForeignKey(a => a.ClubId)
                .OnDelete(DeleteBehavior.Cascade);

            b.HasOne(a => a.Author)
                .WithMany()
                .HasForeignKey(a => a.AuthorId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        builder.Entity<ChatMessage>(b =>
        {
            b.HasIndex(m => new { m.ChannelType, m.ChannelKey, m.CreatedAtUtc });
            b.Property(m => m.ChannelKey).IsRequired().HasMaxLength(120);
            b.Property(m => m.Content).IsRequired().HasMaxLength(2000);
            b.Property(m => m.MediaUrl).HasMaxLength(1000);

            b.HasOne(m => m.Club)
                .WithMany(c => c.ChatMessages)
                .HasForeignKey(m => m.ClubId)
                .OnDelete(DeleteBehavior.Cascade);

            b.HasOne(m => m.User)
                .WithMany()
                .HasForeignKey(m => m.UserId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        builder.Entity<MarketplaceListing>(b =>
        {
            b.HasIndex(l => new { l.IsSold, l.CreatedAtUtc });
            b.HasIndex(l => l.Category);

            b.Property(l => l.Title).IsRequired().HasMaxLength(150);
            b.Property(l => l.Category).IsRequired().HasMaxLength(60);
            b.Property(l => l.Condition).IsRequired().HasMaxLength(60);
            b.Property(l => l.PriceBgn).HasPrecision(10, 2);
            b.Property(l => l.Size).HasMaxLength(60);
            b.Property(l => l.Location).IsRequired().HasMaxLength(120);
            b.Property(l => l.Description).IsRequired().HasMaxLength(3000);

            b.Property(l => l.ImageUrls)
                .HasConversion(stringListConverter, stringListComparer);

            b.HasOne(l => l.Seller)
                .WithMany()
                .HasForeignKey(l => l.SellerId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        builder.Entity<SavedListing>(b =>
        {
            b.HasIndex(s => new { s.ListingId, s.UserId }).IsUnique();

            b.HasOne(s => s.Listing)
                .WithMany(l => l.SavedListings)
                .HasForeignKey(s => s.ListingId)
                .OnDelete(DeleteBehavior.Cascade);

            b.HasOne(s => s.User)
                .WithMany()
                .HasForeignKey(s => s.UserId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        builder.Entity<ListingInquiry>(b =>
        {
            b.HasIndex(i => new { i.ListingId, i.CreatedAtUtc });
            b.Property(i => i.Message).IsRequired().HasMaxLength(2000);

            b.HasOne(i => i.Listing)
                .WithMany(l => l.Inquiries)
                .HasForeignKey(i => i.ListingId)
                .OnDelete(DeleteBehavior.Cascade);

            b.HasOne(i => i.Sender)
                .WithMany()
                .HasForeignKey(i => i.SenderId)
                .OnDelete(DeleteBehavior.Restrict);
        });
    }
}
