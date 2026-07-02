using System.ComponentModel.DataAnnotations;

namespace QuanLyTaiChinh.API.Models;

/// Ghi nhận một lần "trả nợ" giữa hai thành viên: FromUserId trả cho ToUserId.
/// Dùng để cấn trừ dư nợ phát sinh từ các SplitBill.
public class Settlement
{
    [Key]
    public string Id { get; set; } = Guid.NewGuid().ToString();
    public string GroupId { get; set; } = "";   // khóa ngoại → FundGroup
    public string FromUserId { get; set; } = "";
    public string ToUserId { get; set; } = "";
    public int Amount { get; set; }
    public DateTime Date { get; set; }
    public string? Note { get; set; }
}
