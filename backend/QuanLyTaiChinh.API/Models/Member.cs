namespace QuanLyTaiChinh.API.Models;

public class Member
{
    public string GroupId { get; set; } = "";   // khóa ngoại → FundGroup
    public string UserId { get; set; } = "";
    public string Name { get; set; } = "";
    public string Role { get; set; } = "member";
    public int Contributed { get; set; } = 0;
}
