using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using QuanLyTaiChinh.API.Data;
using QuanLyTaiChinh.API.Models;

namespace QuanLyTaiChinh.API.Controllers;

[ApiController]
[Route("api/groups")]
public class GroupController : ControllerBase
{
    private readonly AppDbContext _db;
    private readonly IWebHostEnvironment _env;
    public GroupController(AppDbContext db, IWebHostEnvironment env)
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

    // Lấy nhóm từ DB kèm Members và Transactions
    private FundGroup? LoadGroup(string groupId) =>
        _db.Groups
           .Include(g => g.Members)
           .Include(g => g.Transactions)
           .FirstOrDefault(g => g.Id == groupId);

    // GET /api/groups/current
    [HttpGet("current")]
    public IActionResult GetCurrentGroup()
    {
        var userId = GetUserId();
        if (userId == null) return Unauthorized();

        // Tìm nhóm mà user là thành viên
        var groupId = _db.Members.FirstOrDefault(m => m.UserId == userId)?.GroupId;
        if (groupId == null) return Ok(null);

        var group = LoadGroup(groupId);
        return group == null ? Ok(null) : Ok(ToJson(group));
    }

    // POST /api/groups
    [HttpPost]
    public IActionResult CreateGroup([FromBody] CreateGroupRequest req)
    {
        var userId = GetUserId();
        if (userId == null) return Unauthorized();

        var user = _db.Users.Find(userId);
        if (user == null) return Unauthorized();

        var group = new FundGroup
        {
            Name = req.Name,
            InviteCode = GenCode(),
            Balance = req.InitialBalance,
        };
        _db.Groups.Add(group);
        _db.SaveChanges(); // cần save trước để có group.Id

        _db.Members.Add(new Member
        {
            GroupId = group.Id,
            UserId = userId,
            Name = user.Name,
            Role = "admin",
            Contributed = req.InitialBalance
        });

        if (req.InitialBalance > 0)
        {
            _db.Transactions.Add(new GroupTransaction
            {
                GroupId = group.Id,
                Type = "income",
                Amount = req.InitialBalance,
                Category = "Đóng quỹ",
                ByUserId = userId,
                Date = DateTime.UtcNow,
                Note = "Số dư khởi điểm"
            });
        }

        _db.SaveChanges();
        return Ok(ToJson(LoadGroup(group.Id)!));
    }

    // POST /api/groups/join
    [HttpPost("join")]
    public IActionResult JoinByCode([FromBody] JoinRequest req)
    {
        var userId = GetUserId();
        if (userId == null) return Unauthorized();

        var user = _db.Users.Find(userId);
        if (user == null) return Unauthorized();

        var code = req.Code.Trim().ToUpper();
        var group = _db.Groups.FirstOrDefault(g => g.InviteCode == code);
        if (group == null) return NotFound(new { message = "Mã nhóm không tồn tại" });

        // Thêm vào nhóm nếu chưa có
        if (!_db.Members.Any(m => m.GroupId == group.Id && m.UserId == userId))
        {
            _db.Members.Add(new Member { GroupId = group.Id, UserId = userId, Name = user.Name });
            _db.SaveChanges();
        }

        return Ok(ToJson(LoadGroup(group.Id)!));
    }

    // POST /api/groups/{groupId}/transactions
    [HttpPost("{groupId}/transactions")]
    public IActionResult AddTransaction(string groupId, [FromBody] AddTxRequest req)
    {
        var userId = GetUserId();
        if (userId == null) return Unauthorized();

        var group = LoadGroup(groupId);
        if (group == null) return NotFound();

        // Chỉ admin mới được chi tiền
        if (req.Type == "expense")
        {
            var me = group.Members.FirstOrDefault(m => m.UserId == userId);
            if (me == null || me.Role != "admin")
                return StatusCode(403, new { message = "Chỉ admin mới được chi tiền" });
        }

        _db.Transactions.Add(new GroupTransaction
        {
            GroupId = groupId,
            Type = req.Type,
            Amount = req.Amount,
            Category = req.Category,
            ByUserId = userId,
            Date = req.Date,
            Note = req.Note
        });

        group.Balance += req.Type == "income" ? req.Amount : -req.Amount;

        if (req.Type == "income")
        {
            var member = group.Members.FirstOrDefault(m => m.UserId == userId);
            if (member != null) member.Contributed += req.Amount;
        }

        _db.SaveChanges();
        return Ok(ToJson(LoadGroup(groupId)!));
    }

    // PATCH /api/groups/{groupId}/members/{userId}/role
    [HttpPatch("{groupId}/members/{userId}/role")]
    public IActionResult ChangeRole(string groupId, string userId)
    {
        if (GetUserId() == null) return Unauthorized();
        var group = LoadGroup(groupId);
        if (group == null) return NotFound();

        var member = group.Members.FirstOrDefault(m => m.UserId == userId);
        if (member == null) return NotFound();

        member.Role = member.Role == "admin" ? "member" : "admin";
        _db.SaveChanges();
        return Ok(ToJson(LoadGroup(groupId)!));
    }

    // DELETE /api/groups/{groupId}/members/{userId}
    [HttpDelete("{groupId}/members/{userId}")]
    public IActionResult RemoveMember(string groupId, string userId)
    {
        if (GetUserId() == null) return Unauthorized();
        var group = LoadGroup(groupId);
        if (group == null) return NotFound();

        var member = group.Members.FirstOrDefault(m => m.UserId == userId);
        if (member != null)
        {
            _db.Members.Remove(member);
            _db.SaveChanges();
        }
        return Ok(ToJson(LoadGroup(groupId)!));
    }

    // POST /api/groups/{groupId}/avatar  (multipart/form-data, field "file")
    // Upload ảnh đại diện cho nhóm. Chỉ admin của nhóm mới được đổi.
    [HttpPost("{groupId}/avatar")]
    public async Task<IActionResult> UploadAvatar(string groupId, IFormFile file)
    {
        var userId = GetUserId();
        if (userId == null) return Unauthorized();

        var group = LoadGroup(groupId);
        if (group == null) return NotFound();

        // Chỉ admin được đổi avatar nhóm
        var me = group.Members.FirstOrDefault(m => m.UserId == userId);
        if (me == null || me.Role != "admin")
            return StatusCode(403, new { message = "Chỉ admin mới được đổi ảnh nhóm" });

        if (file == null || file.Length == 0)
            return BadRequest(new { message = "Chưa chọn file" });

        // Chỉ nhận ảnh jpg/png, giới hạn 5MB
        var ext = Path.GetExtension(file.FileName).ToLowerInvariant();
        if (ext != ".jpg" && ext != ".jpeg" && ext != ".png")
            return BadRequest(new { message = "Chỉ chấp nhận ảnh jpg/png" });
        if (file.Length > 5 * 1024 * 1024)
            return BadRequest(new { message = "Ảnh tối đa 5MB" });

        // Lưu vào wwwroot/uploads/groups/{groupId}{ext}
        var webRoot = _env.WebRootPath ?? Path.Combine(_env.ContentRootPath, "wwwroot");
        var dir = Path.Combine(webRoot, "uploads", "groups");
        Directory.CreateDirectory(dir);

        // Xoá ảnh cũ (kể cả khác đuôi) để không tích rác
        foreach (var old in Directory.GetFiles(dir, groupId + ".*"))
            System.IO.File.Delete(old);

        var fileName = groupId + ext;
        var fullPath = Path.Combine(dir, fileName);
        using (var stream = System.IO.File.Create(fullPath))
            await file.CopyToAsync(stream);

        // URL tuyệt đối + tham số ?v= để buộc client tải lại ảnh mới (cache-busting)
        var baseUrl = $"{Request.Scheme}://{Request.Host}";
        var version = DateTime.UtcNow.Ticks;
        group.AvatarUrl = $"{baseUrl}/uploads/groups/{fileName}?v={version}";
        _db.SaveChanges();

        return Ok(ToJson(LoadGroup(groupId)!));
    }

    // GET /api/groups
    [HttpGet]
    public IActionResult GetGroups()
    {
        var userId = GetUserId();
        if (userId == null) return Unauthorized();

        var groupIds = _db.Members
            .Where(m => m.UserId == userId)
            .Select(m => m.GroupId)
            .ToList();

        var groups = groupIds
            .Select(id => LoadGroup(id))
            .Where(g => g != null)
            .Select(g => ToJson(g!))
            .ToList();

        return Ok(groups);
    }

    private object ToJson(FundGroup g)
    {
        // Tra cứu avatar của từng thành viên từ bảng Users (nguồn duy nhất).
        // Nhờ vậy avatar cá nhân tự hiển thị ở mọi nhóm user tham gia.
        var memberIds = g.Members.Select(m => m.UserId).ToList();
        var avatars = _db.Users
            .Where(u => memberIds.Contains(u.Id))
            .ToDictionary(u => u.Id, u => u.AvatarUrl);

        return new
        {
            id = g.Id,
            name = g.Name,
            inviteCode = g.InviteCode,
            balance = g.Balance,
            avatarUrl = g.AvatarUrl,
            members = g.Members.Select(m => new
            {
                userId = m.UserId,
                name = m.Name,
                role = m.Role,
                contributed = m.Contributed,
                avatarUrl = avatars.GetValueOrDefault(m.UserId)
            }),
            transactions = g.Transactions.Select(t => new { id = t.Id, type = t.Type, amount = t.Amount, category = t.Category, byUserId = t.ByUserId, date = t.Date.ToString("o"), note = t.Note })
        };
    }

    private static string GenCode()
    {
        const string chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
        return "QUY-" + new string(Enumerable.Range(0, 4).Select(_ => chars[Random.Shared.Next(chars.Length)]).ToArray());
    }
}

public record CreateGroupRequest(string Name, int InitialBalance);
public record JoinRequest(string Code);
public record AddTxRequest(string Type, int Amount, string Category, DateTime Date, string? Note);
