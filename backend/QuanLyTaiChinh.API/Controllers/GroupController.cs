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

    // Kiểm tra [userId] có một trong các vai trò [roles] trong nhóm không.
    private static bool HasRole(FundGroup group, string? userId, params string[] roles)
    {
        var m = group.Members.FirstOrDefault(x => x.UserId == userId);
        return m != null && roles.Contains(m.Role);
    }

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

        // Chỉ admin hoặc thủ quỹ mới được chi tiền
        if (req.Type == "expense" && !HasRole(group, userId, "admin", "treasurer"))
            return StatusCode(403, new { message = "Chỉ admin hoặc thủ quỹ mới được chi tiền" });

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

    // PUT /api/groups/{groupId}/goal
    // Đặt / cập nhật / xoá mục tiêu quỹ. Chỉ admin của nhóm mới được chỉnh.
    // Gửi amount <= 0 để xoá mục tiêu.
    [HttpPut("{groupId}/goal")]
    public IActionResult SetGoal(string groupId, [FromBody] SetGoalRequest req)
    {
        var userId = GetUserId();
        if (userId == null) return Unauthorized();

        var group = LoadGroup(groupId);
        if (group == null) return NotFound();

        var me = group.Members.FirstOrDefault(m => m.UserId == userId);
        if (me == null || me.Role != "admin")
            return StatusCode(403, new { message = "Chỉ admin mới được đặt mục tiêu quỹ" });

        if (req.Amount <= 0)
        {
            group.GoalAmount = 0;
            group.GoalName = null;
        }
        else
        {
            group.GoalAmount = req.Amount;
            group.GoalName = string.IsNullOrWhiteSpace(req.Name) ? null : req.Name.Trim();
        }

        _db.SaveChanges();
        return Ok(ToJson(LoadGroup(groupId)!));
    }

    // PATCH /api/groups/{groupId}/members/{userId}/role
    // Đặt vai trò cho thành viên: "member" | "treasurer" | "admin".
    // Chỉ admin của nhóm mới được đổi, và không tự đổi vai trò của chính mình.
    [HttpPatch("{groupId}/members/{userId}/role")]
    public IActionResult ChangeRole(string groupId, string userId, [FromBody] SetRoleRequest req)
    {
        var callerId = GetUserId();
        if (callerId == null) return Unauthorized();
        var group = LoadGroup(groupId);
        if (group == null) return NotFound();
        if (!HasRole(group, callerId, "admin"))
            return StatusCode(403, new { message = "Chỉ admin mới được đổi vai trò" });
        if (callerId == userId)
            return BadRequest(new { message = "Không thể tự đổi vai trò của chính mình" });

        var allowed = new[] { "member", "treasurer", "admin" };
        if (!allowed.Contains(req.Role))
            return BadRequest(new { message = "Vai trò không hợp lệ" });

        var member = group.Members.FirstOrDefault(m => m.UserId == userId);
        if (member == null) return NotFound();

        member.Role = req.Role;
        _db.SaveChanges();
        return Ok(ToJson(LoadGroup(groupId)!));
    }

    // DELETE /api/groups/{groupId}/members/{userId}
    // Xoá thành viên khỏi nhóm. Chỉ admin, và không tự xoá chính mình.
    [HttpDelete("{groupId}/members/{userId}")]
    public IActionResult RemoveMember(string groupId, string userId)
    {
        var callerId = GetUserId();
        if (callerId == null) return Unauthorized();
        var group = LoadGroup(groupId);
        if (group == null) return NotFound();
        if (!HasRole(group, callerId, "admin"))
            return StatusCode(403, new { message = "Chỉ admin mới được xoá thành viên" });
        if (callerId == userId)
            return BadRequest(new { message = "Không thể tự xoá chính mình" });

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

    // ── CHIA TIỀN (Splitwise) ────────────────────────────────────────────

    // POST /api/groups/{groupId}/splits
    // Tạo một khoản chia tiền. Người gọi phải là thành viên nhóm.
    // shares: danh sách { userId, amount }; tổng amount phải bằng totalAmount.
    [HttpPost("{groupId}/splits")]
    public IActionResult AddSplit(string groupId, [FromBody] AddSplitRequest req)
    {
        var userId = GetUserId();
        if (userId == null) return Unauthorized();

        var group = LoadGroup(groupId);
        if (group == null) return NotFound();
        // Mọi thành viên trong nhóm đều được tạo khoản chia.
        if (!group.Members.Any(m => m.UserId == userId))
            return StatusCode(403, new { message = "Bạn không thuộc nhóm này" });

        if (string.IsNullOrWhiteSpace(req.Title))
            return BadRequest(new { message = "Thiếu tên khoản chi" });
        if (req.TotalAmount <= 0)
            return BadRequest(new { message = "Số tiền phải lớn hơn 0" });
        if (req.Shares == null || req.Shares.Count == 0)
            return BadRequest(new { message = "Chưa chọn người chia" });
        if (!group.Members.Any(m => m.UserId == req.PayerUserId))
            return BadRequest(new { message = "Người trả không thuộc nhóm" });

        var memberIds = group.Members.Select(m => m.UserId).ToHashSet();
        if (req.Shares.Any(s => !memberIds.Contains(s.UserId)))
            return BadRequest(new { message = "Có người chia không thuộc nhóm" });
        if (req.Shares.Sum(s => s.Amount) != req.TotalAmount)
            return BadRequest(new { message = "Tổng phần chia phải bằng tổng tiền" });

        var bill = new SplitBill
        {
            GroupId = groupId,
            PayerUserId = req.PayerUserId,
            Title = req.Title.Trim(),
            TotalAmount = req.TotalAmount,
            Date = req.Date,
            Note = req.Note,
            CreatedByUserId = userId,
            Shares = req.Shares
                .Where(s => s.Amount != 0)
                .Select(s => new SplitShare { UserId = s.UserId, Amount = s.Amount })
                .ToList(),
        };
        _db.SplitBills.Add(bill);
        _db.SaveChanges();
        return Ok(ToJson(LoadGroup(groupId)!));
    }

    // DELETE /api/groups/{groupId}/splits/{splitId}
    // Xoá khoản chia. Chỉ người tạo hoặc admin nhóm mới được xoá.
    [HttpDelete("{groupId}/splits/{splitId}")]
    public IActionResult DeleteSplit(string groupId, string splitId)
    {
        var userId = GetUserId();
        if (userId == null) return Unauthorized();

        var group = LoadGroup(groupId);
        if (group == null) return NotFound();

        var bill = _db.SplitBills.FirstOrDefault(b => b.Id == splitId && b.GroupId == groupId);
        if (bill == null) return NotFound();

        if (!HasRole(group, userId, "admin"))
            return StatusCode(403, new { message = "Chỉ admin mới được xoá khoản chia" });

        _db.SplitBills.Remove(bill); // Shares xoá theo cascade
        _db.SaveChanges();
        return Ok(ToJson(LoadGroup(groupId)!));
    }

    // POST /api/groups/{groupId}/settlements
    // Ghi nhận một lần trả nợ: from trả cho to một khoản. Người gọi phải là thành viên.
    [HttpPost("{groupId}/settlements")]
    public IActionResult AddSettlement(string groupId, [FromBody] AddSettlementRequest req)
    {
        var userId = GetUserId();
        if (userId == null) return Unauthorized();

        var group = LoadGroup(groupId);
        if (group == null) return NotFound();
        // Mọi thành viên trong nhóm đều được ghi nhận trả nợ.
        if (!group.Members.Any(m => m.UserId == userId))
            return StatusCode(403, new { message = "Bạn không thuộc nhóm này" });

        if (req.Amount <= 0)
            return BadRequest(new { message = "Số tiền phải lớn hơn 0" });
        if (req.FromUserId == req.ToUserId)
            return BadRequest(new { message = "Người trả và người nhận phải khác nhau" });

        var memberIds = group.Members.Select(m => m.UserId).ToHashSet();
        if (!memberIds.Contains(req.FromUserId) || !memberIds.Contains(req.ToUserId))
            return BadRequest(new { message = "Người trả/nhận không thuộc nhóm" });

        _db.Settlements.Add(new Settlement
        {
            GroupId = groupId,
            FromUserId = req.FromUserId,
            ToUserId = req.ToUserId,
            Amount = req.Amount,
            Date = req.Date,
            Note = req.Note,
        });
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
            goalAmount = g.GoalAmount,
            goalName = g.GoalName,
            members = g.Members.Select(m => new
            {
                userId = m.UserId,
                name = m.Name,
                role = m.Role,
                contributed = m.Contributed,
                avatarUrl = avatars.GetValueOrDefault(m.UserId)
            }),
            transactions = g.Transactions.Select(t => new { id = t.Id, type = t.Type, amount = t.Amount, category = t.Category, byUserId = t.ByUserId, date = t.Date.ToString("o"), note = t.Note }),
            splits = _db.SplitBills
                .Where(b => b.GroupId == g.Id)
                .Include(b => b.Shares)
                .OrderByDescending(b => b.Date)
                .Select(b => new
                {
                    id = b.Id,
                    payerUserId = b.PayerUserId,
                    title = b.Title,
                    totalAmount = b.TotalAmount,
                    date = b.Date.ToString("o"),
                    note = b.Note,
                    createdByUserId = b.CreatedByUserId,
                    shares = b.Shares.Select(s => new { userId = s.UserId, amount = s.Amount })
                })
                .ToList(),
            settlements = _db.Settlements
                .Where(s => s.GroupId == g.Id)
                .OrderByDescending(s => s.Date)
                .Select(s => new
                {
                    id = s.Id,
                    fromUserId = s.FromUserId,
                    toUserId = s.ToUserId,
                    amount = s.Amount,
                    date = s.Date.ToString("o"),
                    note = s.Note
                })
                .ToList()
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
public record SetRoleRequest(string Role);
public record SetGoalRequest(int Amount, string? Name);
public record ShareInput(string UserId, int Amount);
public record AddSplitRequest(string PayerUserId, string Title, int TotalAmount, DateTime Date, string? Note, List<ShareInput> Shares);
public record AddSettlementRequest(string FromUserId, string ToUserId, int Amount, DateTime Date, string? Note);
