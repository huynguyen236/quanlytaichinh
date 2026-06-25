using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.FileProviders;
using QuanLyTaiChinh.API.Data;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllers();

// Đăng ký DbContext dùng SQL Server
builder.Services.AddDbContext<AppDbContext>(options =>
    options.UseSqlServer(builder.Configuration.GetConnectionString("DefaultConnection")));

// Cho phép Flutter gọi API (không bị chặn CORS)
builder.Services.AddCors(options =>
{
    options.AddDefaultPolicy(policy =>
    {
        policy.AllowAnyOrigin()
              .AllowAnyMethod()
              .AllowAnyHeader();
    });
});

var app = builder.Build();

// Tự động tạo / cập nhật DB khi khởi động (thay cho dotnet ef database update thủ công)
using (var scope = app.Services.CreateScope())
{
    var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
    db.Database.Migrate();
}

app.UseCors();

// Phục vụ file tĩnh trong wwwroot (ảnh avatar upload nằm ở wwwroot/uploads).
// Tạo sẵn thư mục và trỏ rõ ràng để không phụ thuộc WebRootPath (có thể null
// nếu wwwroot chưa tồn tại lúc khởi động).
var webRoot = Path.Combine(app.Environment.ContentRootPath, "wwwroot");
Directory.CreateDirectory(webRoot);
app.UseStaticFiles(new StaticFileOptions
{
    FileProvider = new PhysicalFileProvider(webRoot),
    RequestPath = "",
});

app.MapControllers();
app.Run();
