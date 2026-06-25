using Microsoft.EntityFrameworkCore;
using QuanLyTaiChinh.API.Models;

namespace QuanLyTaiChinh.API.Data;

// DbContext là "cầu nối" giữa code C# và database.
// Mỗi DbSet<T> tương ứng 1 bảng trong DB.
public class AppDbContext : DbContext
{
    public AppDbContext(DbContextOptions<AppDbContext> options) : base(options) { }

    public DbSet<AppUser> Users => Set<AppUser>();
    public DbSet<FundGroup> Groups => Set<FundGroup>();
    public DbSet<Member> Members => Set<Member>();
    public DbSet<GroupTransaction> Transactions => Set<GroupTransaction>();
    public DbSet<UserToken> Tokens => Set<UserToken>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        // Member không có Id riêng → dùng khóa kép (GroupId + UserId)
        modelBuilder.Entity<Member>()
            .HasKey(m => new { m.GroupId, m.UserId });

        // Quan hệ: FundGroup có nhiều Member
        modelBuilder.Entity<FundGroup>()
            .HasMany(g => g.Members)
            .WithOne()
            .HasForeignKey(m => m.GroupId)
            .OnDelete(DeleteBehavior.Cascade);

        // Quan hệ: FundGroup có nhiều GroupTransaction
        modelBuilder.Entity<FundGroup>()
            .HasMany(g => g.Transactions)
            .WithOne()
            .HasForeignKey(t => t.GroupId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}
