namespace QuanLyTaiChinh.API.Models;

public class Member
{
    public string GroupId { get; set; } = "";   // khóa ngoại → FundGroup
    public string UserId { get; set; } = "";
    public string Name { get; set; } = "";
    // Vai trò: "member" (chỉ đóng quỹ) | "treasurer" (thủ quỹ — được Chi tiền)
    // | "admin" (toàn quyền: chia tiền, quản lý thành viên/nhóm).
    public string Role { get; set; } = "member";
    public int Contributed { get; set; } = 0;
}
