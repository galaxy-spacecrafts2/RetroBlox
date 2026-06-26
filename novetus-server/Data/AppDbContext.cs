using Microsoft.EntityFrameworkCore;
using RobloxServer.Models;

namespace RobloxServer.Data;

public class AppDbContext : DbContext
{
    public AppDbContext(DbContextOptions<AppDbContext> options) : base(options) { }

    public DbSet<User> Users => Set<User>();
    public DbSet<CharacterData> Characters => Set<CharacterData>();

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
    }
}
