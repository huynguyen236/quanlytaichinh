using System.ComponentModel.DataAnnotations;

namespace QuanLyTaiChinh.API.Models;

public class AppUser
{
    [Key]
    public string Id { get; set; } = Guid.NewGuid().ToString();
    public string Name { get; set; } = "";
    public string Email { get; set; } = "";
    public string Password { get; set; } = ""; // TODO: hash bcrypt trước khi lưu
    public string? AvatarUrl { get; set; } // ảnh đại diện người dùng (null = chưa đặt)
}
