import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/group.dart';
import '../models/member.dart';
import '../models/split_bill.dart';
import '../models/transaction.dart';
import 'api_service.dart';

class GroupRepository extends ChangeNotifier {
  final String token;

  List<FundGroup> _groups = [];
  String? _currentGroupId;

  GroupRepository({required this.token}) {
    // Tự load nhóm khi khởi tạo
    loadGroups();
  }

  // ── Getters ──────────────────────────────
  List<FundGroup> get groups => List.unmodifiable(_groups);
  // Nhóm đang xem được xác định rõ ràng qua selectGroup (GroupShell set theo
  // route /group/:gid). Không tự rơi về nhóm đầu tiên để tránh hiện nhầm nhóm.
  FundGroup? get currentGroup =>
      _groups.where((g) => g.id == _currentGroupId).firstOrNull;
  bool get hasGroup => currentGroup != null;
  List<Member> get members => currentGroup?.members ?? [];
  String get inviteCode => currentGroup?.inviteCode ?? '';
  int get currentBalance => currentGroup?.balance ?? 0;
  int get totalIncome => currentGroup?.totalIncome ?? 0;
  int get totalExpense => currentGroup?.totalExpense ?? 0;

  /// Tổng nợ chia tiền của [userId] trên **tất cả** nhóm (đồng, >= 0) và số
  /// nhóm mà họ đang nợ. Dùng cho tính năng tự động nhắc trả nợ.
  ({int total, int groupCount}) splitDebtSummary(String userId) {
    var total = 0;
    var count = 0;
    for (final g in _groups) {
      final net = g.splitNetByUser[userId] ?? 0;
      if (net < 0) {
        total += -net;
        count++;
      }
    }
    return (total: total, groupCount: count);
  }

  bool isAdmin(String userId) {
    for (final m in members) {
      if (m.userId == userId) return m.isAdmin;
    }
    return false;
  }

  /// [userId] có được Chi tiền không (admin hoặc thủ quỹ).
  bool canExpense(String userId) {
    for (final m in members) {
      if (m.userId == userId) return m.canExpense;
    }
    return false;
  }

  void selectGroup(String groupId) {
    _currentGroupId = groupId;
    notifyListeners();
  }

  Map<String, int> categoryBreakdown({DateTimeRange? range}) {
    final result = <String, int>{};
    if (currentGroup == null) return result;
    for (final t in currentGroup!.transactions) {
      if (t.type != TxType.expense) continue;
      if (range != null && !_inRange(t.date, range)) continue;
      result.update(t.category, (v) => v + t.amount, ifAbsent: () => t.amount);
    }
    return result;
  }

  List<GroupTransaction> transactionsInRange(DateTimeRange? range) {
    if (currentGroup == null) return [];
    return currentGroup!.transactions
        .where((t) => range == null || _inRange(t.date, range))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  bool _inRange(DateTime d, DateTimeRange r) {
    final start = DateTime(r.start.year, r.start.month, r.start.day);
    final end = DateTime(r.end.year, r.end.month, r.end.day, 23, 59, 59);
    return !d.isBefore(start) && !d.isAfter(end);
  }

  // ── API calls ────────────────────────────

  Future<void> loadGroups() async {
    if (token.isEmpty) return;
    try {
      final list = await ApiService.getGroups(token);
      _groups = list.map((j) => _groupFromJson(j as Map<String, dynamic>)).toList();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> loadCurrentGroup() async {
    if (token.isEmpty) return;
    final data = await ApiService.getCurrentGroup(token);
    if (data['id'] != null) {
      _upsert(_groupFromJson(data));
    }
    notifyListeners();
  }

  Future<void> createGroup({
    required String name,
    required int initialBalance,
    required AppUser creator,
  }) async {
    final data = await ApiService.createGroup(token, name, initialBalance);
    final group = _groupFromJson(data);
    _upsert(group);
    _currentGroupId = group.id;
    notifyListeners();
  }

  Future<void> joinByCode(String code, AppUser user) async {
    final data = await ApiService.joinByCode(token, code);
    final group = _groupFromJson(data);
    _upsert(group);
    _currentGroupId = group.id;
    notifyListeners();
  }

  Future<void> addTransaction({
    required TxType type,
    required int amount,
    required String category,
    required DateTime date,
    required String byUserId,
    String? note,
  }) async {
    if (currentGroup == null) return;
    final data = await ApiService.addTransaction(
      token, currentGroup!.id,
      type: type == TxType.income ? 'income' : 'expense',
      amount: amount, category: category, date: date, note: note,
    );
    _upsert(_groupFromJson(data));
    notifyListeners();
  }

  /// Tạo một khoản chia tiền cho nhóm hiện tại.
  /// [shares] là { userId, amount }; tổng phải bằng [totalAmount].
  Future<void> addSplit({
    required String payerUserId,
    required String title,
    required int totalAmount,
    required DateTime date,
    required List<Map<String, dynamic>> shares,
    String? note,
  }) async {
    if (currentGroup == null) return;
    final data = await ApiService.addSplit(
      token,
      currentGroup!.id,
      payerUserId: payerUserId,
      title: title,
      totalAmount: totalAmount,
      date: date,
      shares: shares,
      note: note,
    );
    _upsert(_groupFromJson(data));
    notifyListeners();
  }

  /// Xoá một khoản chia (chỉ người tạo hoặc admin — backend tự kiểm tra).
  Future<void> deleteSplit(String splitId) async {
    if (currentGroup == null) return;
    final data =
        await ApiService.deleteSplit(token, currentGroup!.id, splitId);
    _upsert(_groupFromJson(data));
    notifyListeners();
  }

  /// Ghi nhận một lần trả nợ giữa hai thành viên.
  Future<void> addSettlement({
    required String fromUserId,
    required String toUserId,
    required int amount,
    required DateTime date,
    String? note,
  }) async {
    if (currentGroup == null) return;
    final data = await ApiService.addSettlement(
      token,
      currentGroup!.id,
      fromUserId: fromUserId,
      toUserId: toUserId,
      amount: amount,
      date: date,
      note: note,
    );
    _upsert(_groupFromJson(data));
    notifyListeners();
  }

  /// Upload ảnh đại diện cho nhóm hiện tại (chỉ admin — backend tự kiểm tra).
  Future<void> uploadGroupAvatar(String filePath) async {
    if (currentGroup == null) return;
    final data =
        await ApiService.uploadGroupAvatar(token, currentGroup!.id, filePath);
    _upsert(_groupFromJson(data));
    notifyListeners();
  }

  /// Đặt / cập nhật / xoá mục tiêu quỹ cho nhóm hiện tại (amount <= 0 để xoá).
  Future<void> setGoal({required int amount, String? name}) async {
    if (currentGroup == null) return;
    final data = await ApiService.setGoal(
      token,
      currentGroup!.id,
      amount: amount,
      name: name,
    );
    _upsert(_groupFromJson(data));
    notifyListeners();
  }

  /// Đặt vai trò cho một thành viên ([MemberRole.member] / .treasurer / .admin).
  Future<void> setMemberRole(String userId, String role) async {
    if (currentGroup == null) return;
    final data =
        await ApiService.changeRole(token, currentGroup!.id, userId, role);
    _upsert(_groupFromJson(data));
    notifyListeners();
  }

  Future<void> removeMember(String userId) async {
    if (currentGroup == null) return;
    final data = await ApiService.removeMember(token, currentGroup!.id, userId);
    _upsert(_groupFromJson(data));
    notifyListeners();
  }

  // ── Helpers ──────────────────────────────

  void _upsert(FundGroup group) {
    final i = _groups.indexWhere((g) => g.id == group.id);
    if (i >= 0) {
      _groups[i] = group;
    } else {
      _groups.add(group);
    }
  }

  FundGroup _groupFromJson(Map<String, dynamic> json) {
    final membersJson = json['members'] as List<dynamic>? ?? [];
    final members = membersJson.map((m) {
      final map = m as Map<String, dynamic>;
      return Member(
        userId: map['userId'] as String,
        name: map['name'] as String,
        avatarUrl: map['avatarUrl'] as String?,
        role: map['role'] as String? ?? MemberRole.member,
        contributed: (map['contributed'] as num?)?.toInt() ?? 0,
      );
    }).toList();

    final txsJson = json['transactions'] as List<dynamic>? ?? [];
    final transactions = txsJson.map((t) {
      final map = t as Map<String, dynamic>;
      return GroupTransaction(
        id: map['id'] as String,
        type: (map['type'] as String) == 'income' ? TxType.income : TxType.expense,
        amount: (map['amount'] as num).toInt(),
        category: map['category'] as String,
        byUserId: map['byUserId'] as String,
        date: DateTime.parse(map['date'] as String),
        note: map['note'] as String?,
      );
    }).toList();

    final splitsJson = json['splits'] as List<dynamic>? ?? [];
    final splits = splitsJson
        .map((s) => SplitBill.fromJson(s as Map<String, dynamic>))
        .toList();

    final settlementsJson = json['settlements'] as List<dynamic>? ?? [];
    final settlements = settlementsJson
        .map((s) => Settlement.fromJson(s as Map<String, dynamic>))
        .toList();

    return FundGroup(
      id: json['id'] as String,
      name: json['name'] as String,
      inviteCode: json['inviteCode'] as String,
      balance: (json['balance'] as num).toInt(),
      members: members,
      transactions: transactions,
      splits: splits,
      settlements: settlements,
      avatarUrl: json['avatarUrl'] as String?,
      goalAmount: (json['goalAmount'] as num?)?.toInt() ?? 0,
      goalName: json['goalName'] as String?,
    );
  }
}
