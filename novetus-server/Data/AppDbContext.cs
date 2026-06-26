using Microsoft.EntityFrameworkCore;
using RobloxServer.Models;

namespace RobloxServer.Data;

public class AppDbContext : DbContext
{
    public AppDbContext(DbContextOptions<AppDbContext> options) : base(options) { }

    public DbSet<User> Users => Set<User>();
    public DbSet<CharacterData> Characters => Set<CharacterData>();
    public DbSet<ForumCategory> ForumCategories => Set<ForumCategory>();
    public DbSet<ForumThread> ForumThreads => Set<ForumThread>();
    public DbSet<ForumPost> ForumPosts => Set<ForumPost>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<User>()
            .HasIndex(u => u.Username)
            .IsUnique();

        modelBuilder.Entity<User>()
            .HasIndex(u => u.Email)
            .IsUnique();

        modelBuilder.Entity<User>()
            .HasOne(u => u.Character)
            .WithOne(c => c.User)
            .HasForeignKey<CharacterData>(c => c.UserId);

        modelBuilder.Entity<ForumCategory>()
            .HasMany(c => c.Threads)
            .WithOne(t => t.Category)
            .HasForeignKey(t => t.CategoryId);

        modelBuilder.Entity<ForumThread>()
            .HasMany(t => t.Posts)
            .WithOne(p => p.Thread)
            .HasForeignKey(p => p.ThreadId);

        modelBuilder.Entity<ForumThread>()
            .HasOne(t => t.Author)
            .WithMany()
            .HasForeignKey(t => t.AuthorId)
            .OnDelete(DeleteBehavior.Restrict);

        modelBuilder.Entity<ForumPost>()
            .HasOne(p => p.Author)
            .WithMany()
            .HasForeignKey(p => p.AuthorId)
            .OnDelete(DeleteBehavior.Restrict);

        modelBuilder.Entity<ForumCategory>().HasData(
            new ForumCategory { Id = 1, Name = "General Discussion", Description = "Talk about anything ROBLOX related!", IconUrl = "/images/forum_general.png", SortOrder = 1, CreatedAt = new DateTime(2010, 1, 1, 0, 0, 0, DateTimeKind.Utc) },
            new ForumCategory { Id = 2, Name = "Roblox Studio Help", Description = "Get help building your places in Roblox Studio!", IconUrl = "/images/forum_studio.png", SortOrder = 2, CreatedAt = new DateTime(2010, 1, 1, 0, 0, 0, DateTimeKind.Utc) },
            new ForumCategory { Id = 3, Name = "Scripters Hangout", Description = "A place to share and discuss Lua scripts.", IconUrl = "/images/forum_script.png", SortOrder = 3, CreatedAt = new DateTime(2010, 1, 1, 0, 0, 0, DateTimeKind.Utc) },
            new ForumCategory { Id = 4, Name = "Clans & Guilds", Description = "Recruit members and show off your clan!", IconUrl = "/images/forum_clans.png", SortOrder = 4, CreatedAt = new DateTime(2010, 1, 1, 0, 0, 0, DateTimeKind.Utc) },
            new ForumCategory { Id = 5, Name = "Off Topic", Description = "Non-ROBLOX discussion goes here.", IconUrl = "/images/forum_offtopic.png", SortOrder = 5, CreatedAt = new DateTime(2010, 1, 1, 0, 0, 0, DateTimeKind.Utc) },
            new ForumCategory { Id = 6, Name = "Roblox News & Announcements", Description = "Official news and updates about ROBLOX.", IconUrl = "/images/forum_news.png", SortOrder = 6, CreatedAt = new DateTime(2010, 1, 1, 0, 0, 0, DateTimeKind.Utc) }
        );
    }
}
