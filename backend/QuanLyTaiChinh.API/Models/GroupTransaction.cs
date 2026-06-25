using System.ComponentModel.DataAnnotations;

namespace QuanLyTaiChinh.API.Models;

public class GroupTransaction
{
    [Key]
    public string Id { get; set; } = Guid.NewGuid().ToString();
    public string GroupId { get; set; } = "";   // khóa ngoại → FundGroup
    public string Type { get; set; } = "income";
    public int Amount { get; set; }
    public string Category { get; set; } = "";
    public string ByUserId { get; set; } = "";
    public DateTime Date { get; set; }
    public string? Note { get; set; }
}
