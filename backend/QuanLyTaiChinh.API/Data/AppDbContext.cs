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
    public DbSet<SplitBill> SplitBills => Set<SplitBill>();
    public DbSet<SplitShare> SplitShares => Set<SplitShare>();
    public DbSet<Settlement> Settlements => Set<Settlement>();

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

        // Quan hệ: SplitBill có nhiều SplitShare; xoá bill thì xoá luôn share
        modelBuilder.Entity<SplitBill>()
            .HasMany(b => b.Shares)
            .WithOne()
            .HasForeignKey(s => s.SplitBillId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}
