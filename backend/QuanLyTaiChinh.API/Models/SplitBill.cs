using System.ComponentModel.DataAnnotations;

namespace QuanLyTaiChinh.API.Models;

/// Một khoản chi cần chia tiền (kiểu Splitwise).
/// Người trả (PayerUserId) đã ứng tiền; các thành viên trong Shares "nợ" lại
/// phần của mình. Không đụng tới số dư quỹ chung.
public class SplitBill
{
    [Key]
    public string Id { get; set; } = Guid.NewGuid().ToString();
    public string GroupId { get; set; } = "";   // khóa ngoại → FundGroup

    /// Người đã ứng tiền trả khoản này.
    public string PayerUserId { get; set; } = "";

    public string Title { get; set; } = "";
    public int TotalAmount { get; set; }
    public DateTime Date { get; set; }
    public string? Note { get; set; }

    /// Người tạo khoản chia (để hiển thị / kiểm tra quyền xoá).
    public string CreatedByUserId { get; set; } = "";

    // Phần mỗi thành viên phải gánh. Tổng các Amount = TotalAmount.
    public List<SplitShare> Shares { get; set; } = [];
}

/// Phần một thành viên phải gánh trong một SplitBill.
public class SplitShare
{
    [Key]
    public string Id { get; set; } = Guid.NewGuid().ToString();
    public string SplitBillId { get; set; } = "";   // khóa ngoại → SplitBill
    public string UserId { get; set; } = "";
    public int Amount { get; set; }
}
