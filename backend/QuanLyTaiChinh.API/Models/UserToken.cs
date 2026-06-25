using System.ComponentModel.DataAnnotations;

namespace QuanLyTaiChinh.API.Models;

// Lưu token đăng nhập vào DB thay vì RAM
public class UserToken
{
    [Key]
    public string Token { get; set; } = "";
    public string UserId { get; set; } = "";
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
