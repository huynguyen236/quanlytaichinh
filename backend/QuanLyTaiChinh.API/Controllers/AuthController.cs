using Microsoft.AspNetCore.Mvc;
using QuanLyTaiChinh.API.Data;
using QuanLyTaiChinh.API.Models;

namespace QuanLyTaiChinh.API.Controllers;

[ApiController]
[Route("api/auth")]
public class AuthController : ControllerBase
{
    private readonly AppDbContext _db;

    // ASP.NET Core tự inject DbContext vào đây (Dependency Injection)
    public AuthController(AppDbContext db) => _db = db;

    // POST /api/auth/login
    [HttpPost("login")]
    public IActionResult Login([FromBody] LoginRequest req)
    {
        var user = _db.Users.FirstOrDefault(u => u.Email == req.Email && u.Password == req.Password);
        if (user == null)
            return Unauthorized(new { message = "Email hoặc mật khẩu không đúng" });

        var token = SaveToken(user.Id);
        return Ok(new { token, user = new { id = user.Id, name = user.Name, email = user.Email, avatarUrl = user.AvatarUrl } });
    }

    // POST /api/auth/register
    [HttpPost("register")]
    public IActionResult Register([FromBody] RegisterRequest req)
    {
        if (_db.Users.Any(u => u.Email == req.Email))
            return BadRequest(new { message = "Email đã được sử dụng" });

        var newUser = new AppUser { Name = req.Name, Email = req.Email, Password = req.Password };
        _db.Users.Add(newUser);
        _db.SaveChanges();

        var token = SaveToken(newUser.Id);
        return Ok(new { token, user = new { id = newUser.Id, name = newUser.Name, email = newUser.Email, avatarUrl = newUser.AvatarUrl } });
    }

    // Tạo token, lưu vào DB và trả về chuỗi token
    private string SaveToken(string userId)
    {
        var tokenStr = $"token-{userId}-{Guid.NewGuid():N}";
        _db.Tokens.Add(new UserToken { Token = tokenStr, UserId = userId });
        _db.SaveChanges();
        return tokenStr;
    }
}

public record LoginRequest(string Email, string Password);
public record RegisterRequest(string Name, string Email, string Password);
