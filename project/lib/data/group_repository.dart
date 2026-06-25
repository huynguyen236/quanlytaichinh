import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/group.dart';
import '../models/member.dart';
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

  bool isAdmin(String userId) {
    for (final m in members) {
      if (m.userId == userId) return m.isAdmin;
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

  /// Upload ảnh đại diện cho nhóm hiện tại (chỉ admin — backend tự kiểm tra).
  Future<void> uploadGroupAvatar(String filePath) async {
    if (currentGroup == null) return;
    final data =
        await ApiService.uploadGroupAvatar(token, currentGroup!.id, filePath);
    _upsert(_groupFromJson(data));
    notifyListeners();
  }

  Future<void> changeRole(String userId) async {
    if (currentGroup == null) return;
    final data = await ApiService.changeRole(token, currentGroup!.id, userId);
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
        role: (map['role'] as String?) == 'admin' ? MemberRole.admin : MemberRole.member,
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

    return FundGroup(
      id: json['id'] as String,
      name: json['name'] as String,
      inviteCode: json['inviteCode'] as String,
      balance: (json['balance'] as num).toInt(),
      members: members,
      transactions: transactions,
      avatarUrl: json['avatarUrl'] as String?,
    );
  }
}
