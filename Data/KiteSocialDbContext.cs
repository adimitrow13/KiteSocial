using KiteSocial.API.Models.Entities;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Identity.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore;

namespace KiteSocial.API.Data;

public partial class KiteSocialDbContext : IdentityDbContext<ApplicationUser, IdentityRole<Guid>, Guid>
{
    public KiteSocialDbContext(DbContextOptions<KiteSocialDbContext> options) : base(options)
    {
    }

    public DbSet<Spot> Spots => Set<Spot>();
    public DbSet<KiteSession> KiteSessions => Set<KiteSession>();
    public DbSet<Post> Posts => Set<Post>();
    public DbSet<Comment> Comments => Set<Comment>();
    public DbSet<Like> Likes => Set<Like>();
    public DbSet<RefreshToken> RefreshTokens => Set<RefreshToken>();
    public DbSet<UserFollow> UserFollows => Set<UserFollow>();
    public DbSet<PostMedia> PostMedia => Set<PostMedia>();
    public DbSet<Notification> Notifications => Set<Notification>();
    public DbSet<DeviceToken> DeviceTokens => Set<DeviceToken>();
    public DbSet<SpotAlertSubscription> SpotAlertSubscriptions => Set<SpotAlertSubscription>();

    protected override void OnModelCreating(ModelBuilder builder)
    {
        base.OnModelCreating(builder);

        // ApplicationUser configurations
        builder.Entity<ApplicationUser>(b =>
        {
            b.Property(u => u.FullName).HasMaxLength(100);
            b.Property(u => u.Bio).HasMaxLength(500);

            b.HasOne(u => u.HomeSpot)
                .WithMany()
                .HasForeignKey(u => u.HomeSpotId)
                .OnDelete(DeleteBehavior.SetNull);
        });

        // Spot configurations
        builder.Entity<Spot>(b =>
        {
            b.Property(s => s.Name).IsRequired().HasMaxLength(150);
            b.Property(s => s.ShortName).HasMaxLength(80);
            b.Property(s => s.Country).IsRequired().HasMaxLength(100);
            b.Property(s => s.Region).HasMaxLength(100);
            b.Property(s => s.BestWindDirections).HasMaxLength(100);
            b.Property(s => s.SportsCsv).IsRequired().HasMaxLength(200).HasDefaultValue("Кайт");
            b.Property(s => s.VtmisStationId).HasMaxLength(50);

            b.HasOne(s => s.CreatedBy)
                .WithMany()
                .HasForeignKey(s => s.CreatedById)
                .OnDelete(DeleteBehavior.SetNull);
        });

        // KiteSession configurations
        builder.Entity<KiteSession>(b =>
        {
            b.HasOne(s => s.User)
                .WithMany(u => u.Sessions)
                .HasForeignKey(s => s.UserId)
                .OnDelete(DeleteBehavior.Cascade);

            b.HasOne(s => s.Spot)
                .WithMany(sp => sp.Sessions)
                .HasForeignKey(s => s.SpotId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        // Post configurations
        builder.Entity<Post>(b =>
        {
            b.Property(p => p.Content).IsRequired().HasMaxLength(2000);

            b.HasOne(p => p.User)
                .WithMany(u => u.Posts)
                .HasForeignKey(p => p.UserId)
                .OnDelete(DeleteBehavior.Cascade);

            b.HasOne(p => p.Spot)
                .WithMany(s => s.Posts)
                .HasForeignKey(p => p.SpotId)
                .OnDelete(DeleteBehavior.SetNull);

            b.HasOne(p => p.KiteSession)
                .WithMany(s => s.Posts)
                .HasForeignKey(p => p.KiteSessionId)
                .OnDelete(DeleteBehavior.SetNull);
        });

        // Comment configurations
        builder.Entity<Comment>(b =>
        {
            b.Property(c => c.Content).IsRequired().HasMaxLength(1000);

            b.HasOne(c => c.Post)
                .WithMany(p => p.Comments)
                .HasForeignKey(c => c.PostId)
                .OnDelete(DeleteBehavior.Cascade);

            b.HasOne(c => c.User)
                .WithMany(u => u.Comments)
                .HasForeignKey(c => c.UserId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        // Like configurations (one like per user per post)
        builder.Entity<Like>(b =>
        {
            b.HasIndex(l => new { l.PostId, l.UserId }).IsUnique();

            b.HasOne(l => l.Post)
                .WithMany(p => p.Likes)
                .HasForeignKey(l => l.PostId)
                .OnDelete(DeleteBehavior.Cascade);

            b.HasOne(l => l.User)
                .WithMany(u => u.Likes)
                .HasForeignKey(l => l.UserId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        // RefreshToken configurations
        builder.Entity<RefreshToken>(b =>
        {
            b.Property(rt => rt.TokenHash).IsRequired().HasMaxLength(128);
            b.Property(rt => rt.ReplacedByTokenHash).HasMaxLength(128);
            b.Property(rt => rt.RevokedReason).HasMaxLength(200);

            b.HasIndex(rt => rt.TokenHash).IsUnique();
            b.HasIndex(rt => new { rt.UserId, rt.FamilyId });

            b.HasOne(rt => rt.User)
                .WithMany()
                .HasForeignKey(rt => rt.UserId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        // UserFollow configurations
        builder.Entity<UserFollow>(b =>
        {
            b.HasIndex(uf => new { uf.FollowerId, uf.FolloweeId }).IsUnique();

            b.HasOne(uf => uf.Follower)
                .WithMany()
                .HasForeignKey(uf => uf.FollowerId)
                .OnDelete(DeleteBehavior.Restrict);

            b.HasOne(uf => uf.Followee)
                .WithMany()
                .HasForeignKey(uf => uf.FolloweeId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        // PostMedia configurations
        builder.Entity<PostMedia>(b =>
        {
            b.Property(pm => pm.Url).IsRequired().HasMaxLength(1000);
            b.Property(pm => pm.ThumbnailUrl).HasMaxLength(1000);
            b.Property(pm => pm.MediaType).IsRequired().HasMaxLength(50);

            b.HasIndex(pm => new { pm.PostId, pm.Order });

            b.HasOne(pm => pm.Post)
                .WithMany(p => p.MediaItems)
                .HasForeignKey(pm => pm.PostId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        // Notification configurations
        builder.Entity<Notification>(b =>
        {
            b.Property(n => n.Type).IsRequired().HasMaxLength(100);
            b.Property(n => n.Title).IsRequired().HasMaxLength(200);
            b.Property(n => n.Body).IsRequired().HasMaxLength(1000);
            b.Property(n => n.TargetId).HasMaxLength(200);

            b.HasIndex(n => new { n.UserId, n.IsRead, n.CreatedAtUtc });

            b.HasOne(n => n.User)
                .WithMany()
                .HasForeignKey(n => n.UserId)
                .OnDelete(DeleteBehavior.Cascade);

            b.HasOne(n => n.ActorUser)
                .WithMany()
                .HasForeignKey(n => n.ActorUserId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        // DeviceToken configurations
        builder.Entity<DeviceToken>(b =>
        {
            b.Property(dt => dt.Token).IsRequired().HasMaxLength(512);
            b.Property(dt => dt.Platform).IsRequired().HasMaxLength(50);

            b.HasIndex(dt => new { dt.UserId, dt.Token }).IsUnique();

            b.HasOne(dt => dt.User)
                .WithMany()
                .HasForeignKey(dt => dt.UserId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        // SpotAlertSubscription configurations
        builder.Entity<SpotAlertSubscription>(b =>
        {
            b.HasIndex(s => new { s.UserId, s.SpotId }).IsUnique();

            b.HasOne(s => s.User)
                .WithMany()
                .HasForeignKey(s => s.UserId)
                .OnDelete(DeleteBehavior.Cascade);

            b.HasOne(s => s.Spot)
                .WithMany()
                .HasForeignKey(s => s.SpotId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        OnModelCreatingCommunity(builder);
    }

    partial void OnModelCreatingCommunity(ModelBuilder builder);
}
