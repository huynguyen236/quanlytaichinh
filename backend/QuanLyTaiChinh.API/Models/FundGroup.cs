using System.ComponentModel.DataAnnotations;

namespace QuanLyTaiChinh.API.Models;

public class FundGroup
{
    [Key]
    public string Id { get; set; } = Guid.NewGuid().ToString();
    public string Name { get; set; } = "";
    public string InviteCode { get; set; } = "";
    public int Balance { get; set; }

    // Đường dẫn ảnh đại diện của nhóm (null = chưa có → client dùng icon mặc định)
    public string? AvatarUrl { get; set; }

    // Navigation properties — EF Core tự load khi Include()
    public List<Member> Members { get; set; } = [];
    public List<GroupTransaction> Transactions { get; set; } = [];
}
