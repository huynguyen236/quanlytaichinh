/* =====================================================================
   SEED DATA - Quản lý tài chính nhóm (QuanLyTaiChinh)
   SQL Server (LocalDB). Chạy sau khi đã apply migrations.
   Dùng ID cố định (GUID text) để các khóa ngoại khớp nhau.
   Lưu ý: cột Password đang lưu plaintext (backend chưa hash).
   ===================================================================== */
USE QuanLyTaiChinh;
GO

/* --- Dọn dữ liệu cũ (theo thứ tự phụ thuộc khóa ngoại) --------------- */
DELETE FROM SplitShares;
DELETE FROM SplitBills;
DELETE FROM Settlements;
DELETE FROM Transactions;
DELETE FROM Members;
DELETE FROM Tokens;
DELETE FROM Groups;
DELETE FROM Users;
GO

/* --- 1. Users (12 người) -------------------------------------------- */
INSERT INTO Users (Id, Name, Email, Password, AvatarUrl) VALUES
 ('u-an',    N'Nguyễn Văn An',    'an@example.com',    '123456', NULL),
 ('u-binh',  N'Trần Thị Bình',    'binh@example.com',  '123456', NULL),
 ('u-cuong', N'Lê Quốc Cường',    'cuong@example.com', '123456', NULL),
 ('u-dung',  N'Phạm Tiến Dũng',   'dung@example.com',  '123456', NULL),
 ('u-hoa',   N'Võ Thị Hoa',       'hoa@example.com',   '123456', NULL),
 ('u-giang', N'Đỗ Thị Giang',     'giang@example.com', '123456', NULL),
 ('u-khoa',  N'Bùi Đăng Khoa',    'khoa@example.com',  '123456', NULL),
 ('u-lan',   N'Ngô Thị Lan',      'lan@example.com',   '123456', NULL),
 ('u-minh',  N'Hoàng Nhật Minh',  'minh@example.com',  '123456', NULL),
 ('u-nga',   N'Đặng Thị Nga',     'nga@example.com',   '123456', NULL),
 ('u-phuc',  N'Trịnh Hồng Phúc',  'phuc@example.com',  '123456', NULL),
 ('u-quan',  N'Vũ Anh Quân',      'quan@example.com',  '123456', NULL);
GO

/* --- 2. Groups (4 nhóm) --------------------------------------------- */
INSERT INTO Groups (Id, Name, InviteCode, Balance, AvatarUrl, GoalAmount, GoalName) VALUES
 ('g-phong',  N'Quỹ phòng trọ 302',   'PHONG302', 3200000, NULL, 5000000,  N'Tiệc cuối năm'),
 ('g-dulich', N'Nhóm du lịch Đà Lạt',  'DALAT26',  1500000, NULL, 8000000,  N'Chuyến đi Đà Lạt'),
 ('g-lop',    N'Quỹ lớp PRM393',       'PRM393',   4600000, NULL, 10000000, N'Kỷ yếu & liên hoan'),
 ('g-bongda', N'Đội bóng FC Sài Gòn',  'FCSG24',    900000, NULL, 3000000,  N'Thuê sân & áo đấu');
GO

/* --- 3. Members ------------------------------------------------------ */
/* Nguyễn Văn An (u-an) là ADMIN của cả 4 nhóm để tiện demo.            */
INSERT INTO Members (GroupId, UserId, Name, Role, Contributed) VALUES
 /* Nhóm phòng trọ */
 ('g-phong',  'u-an',    N'Nguyễn Văn An',   'admin',     1200000),
 ('g-phong',  'u-binh',  N'Trần Thị Bình',   'treasurer', 1000000),
 ('g-phong',  'u-cuong', N'Lê Quốc Cường',   'member',     600000),
 ('g-phong',  'u-dung',  N'Phạm Tiến Dũng',  'member',     400000),
 /* Nhóm du lịch */
 ('g-dulich', 'u-an',    N'Nguyễn Văn An',   'admin',      500000),
 ('g-dulich', 'u-hoa',   N'Võ Thị Hoa',      'member',     700000),
 ('g-dulich', 'u-cuong', N'Lê Quốc Cường',   'member',     300000),
 ('g-dulich', 'u-giang', N'Đỗ Thị Giang',    'treasurer',  400000),
 /* Nhóm quỹ lớp */
 ('g-lop',    'u-an',    N'Nguyễn Văn An',   'admin',       0),
 ('g-lop',    'u-khoa',  N'Bùi Đăng Khoa',   'member',     900000),
 ('g-lop',    'u-lan',   N'Ngô Thị Lan',     'treasurer',  900000),
 ('g-lop',    'u-minh',  N'Hoàng Nhật Minh', 'member',     800000),
 ('g-lop',    'u-nga',   N'Đặng Thị Nga',    'member',     800000),
 ('g-lop',    'u-phuc',  N'Trịnh Hồng Phúc', 'member',     700000),
 ('g-lop',    'u-quan',  N'Vũ Anh Quân',     'member',     500000),
 /* Đội bóng */
 ('g-bongda', 'u-an',    N'Nguyễn Văn An',   'admin',       0),
 ('g-bongda', 'u-quan',  N'Vũ Anh Quân',     'member',     300000),
 ('g-bongda', 'u-dung',  N'Phạm Tiến Dũng',  'treasurer',  300000),
 ('g-bongda', 'u-minh',  N'Hoàng Nhật Minh', 'member',     150000),
 ('g-bongda', 'u-phuc',  N'Trịnh Hồng Phúc', 'member',     150000);
GO

/* --- 4. Transactions ------------------------------------------------- */
INSERT INTO Transactions (Id, GroupId, Type, Amount, Category, ByUserId, Date, Note) VALUES
 /* Nhóm phòng trọ */
 ('t-1',  'g-phong',  'income',  1200000, N'Đóng quỹ',   'u-an',    '2026-06-01T09:00:00', N'Đóng quỹ tháng 6'),
 ('t-2',  'g-phong',  'income',  1000000, N'Đóng quỹ',   'u-binh',  '2026-06-01T09:10:00', N'Đóng quỹ tháng 6'),
 ('t-3',  'g-phong',  'income',   600000, N'Đóng quỹ',   'u-cuong', '2026-06-02T18:30:00', NULL),
 ('t-4',  'g-phong',  'income',   400000, N'Đóng quỹ',   'u-dung',  '2026-06-03T20:00:00', NULL),
 ('t-5',  'g-phong',  'expense',  800000, N'Điện nước',   'u-binh',  '2026-06-10T15:00:00', N'Tiền điện nước tháng 6'),
 ('t-6',  'g-phong',  'expense',  400000, N'Internet',    'u-binh',  '2026-06-12T10:00:00', N'Cước mạng'),
 ('t-7',  'g-phong',  'income',  1000000, N'Đóng quỹ',   'u-an',    '2026-07-01T09:00:00', N'Đóng quỹ tháng 7'),
 ('t-8',  'g-phong',  'expense',  350000, N'Vệ sinh',     'u-binh',  '2026-07-05T08:00:00', N'Thuê dọn dẹp'),
 /* Nhóm du lịch */
 ('t-9',  'g-dulich', 'income',   700000, N'Đóng quỹ',   'u-hoa',   '2026-06-05T08:00:00', N'Góp quỹ du lịch'),
 ('t-10', 'g-dulich', 'income',   500000, N'Đóng quỹ',   'u-an',    '2026-06-05T08:30:00', NULL),
 ('t-11', 'g-dulich', 'income',   300000, N'Đóng quỹ',   'u-cuong', '2026-06-06T21:00:00', NULL),
 ('t-12', 'g-dulich', 'income',   400000, N'Đóng quỹ',   'u-giang', '2026-06-06T21:30:00', NULL),
 ('t-13', 'g-dulich', 'expense',  600000, N'Vé xe',       'u-giang', '2026-06-18T07:00:00', N'Vé xe khách 2 chiều'),
 ('t-14', 'g-dulich', 'expense',  200000, N'Ăn uống',     'u-hoa',   '2026-06-19T12:00:00', N'Ăn trưa đoàn'),
 /* Nhóm quỹ lớp */
 ('t-15', 'g-lop',    'income',   900000, N'Đóng quỹ',   'u-khoa',  '2026-05-20T10:00:00', N'Quỹ học kỳ'),
 ('t-16', 'g-lop',    'income',   900000, N'Đóng quỹ',   'u-lan',   '2026-05-20T10:05:00', NULL),
 ('t-17', 'g-lop',    'income',   800000, N'Đóng quỹ',   'u-minh',  '2026-05-21T14:00:00', NULL),
 ('t-18', 'g-lop',    'income',   800000, N'Đóng quỹ',   'u-nga',   '2026-05-21T14:10:00', NULL),
 ('t-19', 'g-lop',    'income',   700000, N'Đóng quỹ',   'u-phuc',  '2026-05-22T09:00:00', NULL),
 ('t-20', 'g-lop',    'income',   500000, N'Đóng quỹ',   'u-quan',  '2026-05-22T09:15:00', NULL),
 ('t-21', 'g-lop',    'expense',  900000, N'In kỷ yếu',   'u-lan',   '2026-06-25T16:00:00', N'Đặt cọc in ấn'),
 ('t-22', 'g-lop',    'expense',  100000, N'Văn phòng phẩm','u-lan', '2026-06-28T11:00:00', N'Băng rôn, bút'),
 /* Đội bóng */
 ('t-23', 'g-bongda', 'income',   300000, N'Đóng quỹ',   'u-quan',  '2026-06-08T18:00:00', NULL),
 ('t-24', 'g-bongda', 'income',   300000, N'Đóng quỹ',   'u-dung',  '2026-06-08T18:05:00', NULL),
 ('t-25', 'g-bongda', 'income',   150000, N'Đóng quỹ',   'u-minh',  '2026-06-09T19:00:00', NULL),
 ('t-26', 'g-bongda', 'income',   150000, N'Đóng quỹ',   'u-phuc',  '2026-06-09T19:10:00', NULL),
 ('t-27', 'g-bongda', 'expense',  200000, N'Thuê sân',    'u-dung',  '2026-06-15T20:00:00', N'Sân bóng tối thứ 7');
GO

/* --- 5. SplitBills + SplitShares (chia tiền kiểu Splitwise) ---------- */
/* Bill 1: Cường ứng 600k tiền ăn, chia đều 4 người (150k)               */
INSERT INTO SplitBills (Id, GroupId, PayerUserId, Title, TotalAmount, Date, Note, CreatedByUserId) VALUES
 ('sb-1', 'g-phong', 'u-cuong', N'Ăn liên hoan', 600000, '2026-06-15T19:00:00', N'Nhậu cuối tuần', 'u-an');
INSERT INTO SplitShares (Id, SplitBillId, UserId, Amount) VALUES
 ('ss-1', 'sb-1', 'u-an',    150000),
 ('ss-2', 'sb-1', 'u-binh',  150000),
 ('ss-3', 'sb-1', 'u-cuong', 150000),
 ('ss-4', 'sb-1', 'u-dung',  150000);

/* Bill 2: Hoa ứng 900k khách sạn, chia đều 3 người (300k)               */
INSERT INTO SplitBills (Id, GroupId, PayerUserId, Title, TotalAmount, Date, Note, CreatedByUserId) VALUES
 ('sb-2', 'g-dulich', 'u-hoa', N'Đặt phòng khách sạn', 900000, '2026-06-20T12:00:00', N'2 đêm', 'u-hoa');
INSERT INTO SplitShares (Id, SplitBillId, UserId, Amount) VALUES
 ('ss-5', 'sb-2', 'u-hoa',   300000),
 ('ss-6', 'sb-2', 'u-an',    300000),
 ('ss-7', 'sb-2', 'u-cuong', 300000);

/* Bill 3: Giang ứng 800k thuê xe máy, chia đều 4 người (200k)           */
INSERT INTO SplitBills (Id, GroupId, PayerUserId, Title, TotalAmount, Date, Note, CreatedByUserId) VALUES
 ('sb-3', 'g-dulich', 'u-giang', N'Thuê xe máy', 800000, '2026-06-21T09:00:00', N'4 xe x 2 ngày', 'u-hoa');
INSERT INTO SplitShares (Id, SplitBillId, UserId, Amount) VALUES
 ('ss-8',  'sb-3', 'u-hoa',   200000),
 ('ss-9',  'sb-3', 'u-an',    200000),
 ('ss-10', 'sb-3', 'u-cuong', 200000),
 ('ss-11', 'sb-3', 'u-giang', 200000);

/* Bill 4: Minh ứng 1.2tr tiệc lớp, chia đều 6 người (200k)              */
INSERT INTO SplitBills (Id, GroupId, PayerUserId, Title, TotalAmount, Date, Note, CreatedByUserId) VALUES
 ('sb-4', 'g-lop', 'u-minh', N'Tiệc chia tay môn', 1200000, '2026-06-30T18:30:00', N'Nhà hàng lẩu', 'u-khoa');
INSERT INTO SplitShares (Id, SplitBillId, UserId, Amount) VALUES
 ('ss-12', 'sb-4', 'u-khoa', 200000),
 ('ss-13', 'sb-4', 'u-lan',  200000),
 ('ss-14', 'sb-4', 'u-minh', 200000),
 ('ss-15', 'sb-4', 'u-nga',  200000),
 ('ss-16', 'sb-4', 'u-phuc', 200000),
 ('ss-17', 'sb-4', 'u-quan', 200000);

/* Bill 5: Dũng ứng 300k nước uống trận đấu, chia đều 4 người (75k)      */
INSERT INTO SplitBills (Id, GroupId, PayerUserId, Title, TotalAmount, Date, Note, CreatedByUserId) VALUES
 ('sb-5', 'g-bongda', 'u-dung', N'Nước & khăn', 300000, '2026-06-15T21:30:00', NULL, 'u-quan');
INSERT INTO SplitShares (Id, SplitBillId, UserId, Amount) VALUES
 ('ss-18', 'sb-5', 'u-quan', 75000),
 ('ss-19', 'sb-5', 'u-dung', 75000),
 ('ss-20', 'sb-5', 'u-minh', 75000),
 ('ss-21', 'sb-5', 'u-phuc', 75000);
GO

/* --- 6. Settlements (trả nợ đã cấn trừ) ------------------------------ */
INSERT INTO Settlements (Id, GroupId, FromUserId, ToUserId, Amount, Date, Note) VALUES
 ('set-1', 'g-phong',  'u-an',    'u-cuong', 150000, '2026-06-16T09:00:00', N'Trả phần ăn liên hoan'),
 ('set-2', 'g-phong',  'u-dung',  'u-cuong', 150000, '2026-06-16T10:00:00', N'Trả phần ăn liên hoan'),
 ('set-3', 'g-dulich', 'u-cuong', 'u-hoa',   300000, '2026-06-21T09:00:00', N'Trả phần khách sạn'),
 ('set-4', 'g-dulich', 'u-an',    'u-giang', 200000, '2026-06-22T08:00:00', N'Trả phần thuê xe'),
 ('set-5', 'g-lop',    'u-nga',   'u-minh',  200000, '2026-07-01T12:00:00', N'Trả phần tiệc lớp'),
 ('set-6', 'g-lop',    'u-quan',  'u-minh',  200000, '2026-07-02T15:00:00', N'Trả phần tiệc lớp'),
 ('set-7', 'g-bongda', 'u-minh',  'u-dung',   75000, '2026-06-16T08:00:00', N'Trả tiền nước');
GO

PRINT N'Seed data đã được chèn thành công.';
GO
