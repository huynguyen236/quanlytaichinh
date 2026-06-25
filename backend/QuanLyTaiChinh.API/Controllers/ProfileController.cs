using Microsoft.AspNetCore.Mvc;
using QuanLyTaiChinh.API.Data;
using QuanLyTaiChinh.API.Models;

namespace QuanLyTaiChinh.API.Controllers;

// Quản lý thông tin cá nhân của người dùng đang đăng nhập:
// xem/sửa tên, đổi mật khẩu, đổi ảnh đại diện.
[ApiController]
[Route("api/profile")]
public class ProfileController : ControllerBase
{
    private readonly AppDbContext _db;
    private readonly IWebHostEnvironment _env;
    public ProfileController(AppDbContext db, IWebHostEnvironment env)
    {
        _db = db;
        _env = env;
    }

    // Lấy userId từ header "Authorization: Bearer <token>"
    private string? GetUserId()
    {
        var auth = Request.Headers.Authorization.FirstOrDefault();
        if (auth == null || !auth.StartsWith("Bearer ")) return null;
        var token = auth["Bearer ".Length..];
        return _db.Tokens.FirstOrDefault(t => t.Token == token)?.UserId;
    }

    private static object ToJson(AppUser u) => new
    {
        id = u.Id,
        name = u.Name,
        email = u.Email,
        avatarUrl = u.AvatarUrl
    };

    // GET /api/profile — lấy thông tin người đang đăng nhập
    [HttpGet]
    public IActionResult GetProfile()
    {
        var userId = GetUserId();
        if (userId == null) return Unauthorized();

        var user = _db.Users.Find(userId);
        if (user == null) return Unauthorized();

        return Ok(ToJson(user));
    }

    // PUT /api/profile — cập nhật tên hiển thị
    [HttpPut]
    public IActionResult UpdateProfile([FromBody] UpdateProfileRequest req)
    {
        var userId = GetUserId();
        if (userId == null) return Unauthorized();

        var user = _db.Users.Find(userId);
        if (user == null) return Unauthorized();

        var name = req.Name?.Trim() ?? "";
        if (name.Length == 0)
            return BadRequest(new { message = "Tên không được để trống" });

        user.Name = name;

        // Đồng bộ tên trong tất cả các nhóm mà user là thành viên
        // (Member lưu bản sao tên để hiển thị nhanh).
        foreach (var m in _db.Members.Where(m => m.UserId == userId))
            m.Name = name;

        _db.SaveChanges();
        return Ok(ToJson(user));
    }

    // PUT /api/profile/password — đổi mật khẩu (cần mật khẩu hiện tại)
    [HttpPut("password")]
    public IActionResult ChangePassword([FromBody] ChangePasswordRequest req)
    {
        var userId = GetUserId();
        if (userId == null) return Unauthorized();

        var user = _db.Users.Find(userId);
        if (user == null) return Unauthorized();

        if (user.Password != req.CurrentPassword)
            return BadRequest(new { message = "Mật khẩu hiện tại không đúng" });

        var newPass = req.NewPassword ?? "";
        if (newPass.Length < 4)
            return BadRequest(new { message = "Mật khẩu mới phải có ít nhất 4 ký tự" });

        user.Password = newPass;
        _db.SaveChanges();
        return Ok(new { message = "Đổi mật khẩu thành công" });
    }

    // POST /api/profile/avatar — upload ảnh đại diện (multipart/form-data, field "file")
    [HttpPost("avatar")]
    public async Task<IActionResult> UploadAvatar(IFormFile file)
    {
        var userId = GetUserId();
        if (userId == null) return Unauthorized();

        var user = _db.Users.Find(userId);
        if (user == null) return Unauthorized();

        if (file == null || file.Length == 0)
            return BadRequest(new { message = "Chưa chọn file" });

        // Chỉ nhận ảnh jpg/png, giới hạn 5MB
        var ext = Path.GetExtension(file.FileName).ToLowerInvariant();
        if (ext != ".jpg" && ext != ".jpeg" && ext != ".png")
            return BadRequest(new { message = "Chỉ chấp nhận ảnh jpg/png" });
        if (file.Length > 5 * 1024 * 1024)
            return BadRequest(new { message = "Ảnh tối đa 5MB" });

        // Lưu vào wwwroot/uploads/users/{userId}{ext}
        var webRoot = _env.WebRootPath ?? Path.Combine(_env.ContentRootPath, "wwwroot");
        var dir = Path.Combine(webRoot, "uploads", "users");
        Directory.CreateDirectory(dir);

        // Xoá ảnh cũ (kể cả khác đuôi) để không tích rác
        foreach (var old in Directory.GetFiles(dir, userId + ".*"))
            System.IO.File.Delete(old);

        var fileName = userId + ext;
        var fullPath = Path.Combine(dir, fileName);
        using (var stream = System.IO.File.Create(fullPath))
            await file.CopyToAsync(stream);

        // URL tuyệt đối + tham số ?v= để buộc client tải lại ảnh mới (cache-busting)
        var baseUrl = $"{Request.Scheme}://{Request.Host}";
        var version = DateTime.UtcNow.Ticks;
        user.AvatarUrl = $"{baseUrl}/uploads/users/{fileName}?v={version}";
        _db.SaveChanges();

        return Ok(ToJson(user));
    }
}

public record UpdateProfileRequest(string Name);
public record ChangePasswordRequest(string CurrentPassword, string NewPassword);
