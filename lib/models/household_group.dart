class HouseholdExpense {
  final String id;
  final String groupId;
  final String description;
  final double amount;
  final String paidBy;
  final List<String> splitAmong;
  final DateTime expenseDate;
  final String category;

  const HouseholdExpense({
    required this.id,
    required this.groupId,
    required this.description,
    required this.amount,
    required this.paidBy,
    required this.splitAmong,
    required this.expenseDate,
    this.category = 'Shared',
  });

  double get sharePerMember =>
      splitAmong.isEmpty ? amount : amount / splitAmong.length;

  Map<String, dynamic> toJson() => {
    'id': id,
    'group_id': groupId,
    'description': description,
    'amount': amount,
    'paid_by': paidBy,
    'split_among': splitAmong,
    'expense_date': expenseDate.toIso8601String(),
    'category': category,
  };

  factory HouseholdExpense.fromJson(Map<String, dynamic> json) =>
      HouseholdExpense(
        id: json['id'] as String,
        groupId: json['group_id'] as String,
        description: json['description'] as String,
        amount: (json['amount'] as num).toDouble(),
        paidBy: json['paid_by'] as String,
        splitAmong: (json['split_among'] as List<dynamic>)
            .map((e) => e.toString())
            .toList(),
        expenseDate: DateTime.parse(json['expense_date'] as String),
        category: json['category']?.toString() ?? 'Shared',
      );
}

class SettleUpTransfer {
  final String fromMember;
  final String toMember;
  final double amount;

  const SettleUpTransfer({
    required this.fromMember,
    required this.toMember,
    required this.amount,
  });
}

class GroupInviteRequest {
  final String id;
  final String groupId;
  final String groupName;
  final String fromIdentifier; // username, email, or phone
  final String targetIdentifier;
  final String status; // 'pending', 'accepted', 'declined'
  final DateTime createdAt;

  const GroupInviteRequest({
    required this.id,
    required this.groupId,
    required this.groupName,
    required this.fromIdentifier,
    required this.targetIdentifier,
    this.status = 'pending',
    required this.createdAt,
  });

  bool get isPending => status == 'pending';

  GroupInviteRequest copyWith({String? status}) => GroupInviteRequest(
    id: id,
    groupId: groupId,
    groupName: groupName,
    fromIdentifier: fromIdentifier,
    targetIdentifier: targetIdentifier,
    status: status ?? this.status,
    createdAt: createdAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'group_id': groupId,
    'group_name': groupName,
    'from_identifier': fromIdentifier,
    'target_identifier': targetIdentifier,
    'status': status,
    'created_at': createdAt.toIso8601String(),
  };

  factory GroupInviteRequest.fromJson(Map<String, dynamic> json) =>
      GroupInviteRequest(
        id: json['id']?.toString() ?? '',
        groupId: json['group_id']?.toString() ?? '',
        groupName: json['group_name']?.toString() ?? 'Group',
        fromIdentifier: json['from_identifier']?.toString() ?? '',
        targetIdentifier: json['target_identifier']?.toString() ?? '',
        status: json['status']?.toString() ?? 'pending',
        createdAt:
            DateTime.tryParse(json['created_at']?.toString() ?? '') ??
            DateTime.now(),
      );
}

class HouseholdGroup {
  final String id;
  final String name;
  final double monthlyBudget;
  final List<String> members;
  final Map<String, String> memberNicknames;
  final List<HouseholdExpense> expenses;
  final DateTime createdAt;

  const HouseholdGroup({
    required this.id,
    required this.name,
    this.monthlyBudget = 0,
    required this.members,
    this.memberNicknames = const {},
    this.expenses = const [],
    required this.createdAt,
  });

  String displayNameFor(String member) {
    final nick = memberNicknames[member]?.trim();
    return (nick != null && nick.isNotEmpty) ? nick : member;
  }

  HouseholdGroup copyWith({
    String? name,
    double? monthlyBudget,
    List<String>? members,
    Map<String, String>? memberNicknames,
    List<HouseholdExpense>? expenses,
  }) => HouseholdGroup(
    id: id,
    name: name ?? this.name,
    monthlyBudget: monthlyBudget ?? this.monthlyBudget,
    members: members ?? this.members,
    memberNicknames: memberNicknames ?? this.memberNicknames,
    expenses: expenses ?? this.expenses,
    createdAt: createdAt,
  );

  double get totalSpent =>
      expenses.fold<double>(0, (sum, e) => sum + e.amount);

  /// Net balance per member: positive = is owed money, negative = owes money.
  Map<String, double> get memberBalances {
    final map = <String, double>{for (final m in members) m: 0};
    for (final e in expenses) {
      map[e.paidBy] = (map[e.paidBy] ?? 0) + e.amount;
      if (e.splitAmong.isNotEmpty) {
        final share = e.amount / e.splitAmong.length;
        for (final m in e.splitAmong) {
          map[m] = (map[m] ?? 0) - share;
        }
      }
    }
    return {
      for (final entry in map.entries)
        entry.key: (entry.value * 100).roundToDouble() / 100,
    };
  }

  /// Greedy minimum-transfer settle-up calculation.
  List<SettleUpTransfer> computeSettlements() {
    final balances = memberBalances;
    final creditors = <MapEntry<String, double>>[];
    final debtors = <MapEntry<String, double>>[];
    for (final entry in balances.entries) {
      if (entry.value > 0.01) {
        creditors.add(entry);
      } else if (entry.value < -0.01) {
        debtors.add(MapEntry(entry.key, -entry.value));
      }
    }
    creditors.sort((a, b) => b.value.compareTo(a.value));
    debtors.sort((a, b) => b.value.compareTo(a.value));

    final result = <SettleUpTransfer>[];
    var i = 0;
    var j = 0;
    while (i < debtors.length && j < creditors.length) {
      final d = debtors[i];
      final c = creditors[j];
      final amt = d.value < c.value ? d.value : c.value;
      if (amt > 0.01) {
        result.add(
          SettleUpTransfer(
            fromMember: d.key,
            toMember: c.key,
            amount: (amt * 100).roundToDouble() / 100,
          ),
        );
      }
      final newD = d.value - amt;
      final newC = c.value - amt;
      if (newD <= 0.01) {
        i++;
      } else {
        debtors[i] = MapEntry(d.key, newD);
      }
      if (newC <= 0.01) {
        j++;
      } else {
        creditors[j] = MapEntry(c.key, newC);
      }
    }
    return result;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'monthly_budget': monthlyBudget,
    'members': members,
    'member_nicknames': memberNicknames,
    'expenses': expenses.map((e) => e.toJson()).toList(),
    'created_at': createdAt.toIso8601String(),
  };

  factory HouseholdGroup.fromJson(Map<String, dynamic> json) {
    final rawNicks = json['member_nicknames'];
    final nicknames = <String, String>{};
    if (rawNicks is Map) {
      rawNicks.forEach((k, v) {
        if (k != null && v != null && v.toString().trim().isNotEmpty) {
          nicknames[k.toString()] = v.toString().trim();
        }
      });
    }
    return HouseholdGroup(
      id: json['id'] as String,
      name: json['name'] as String,
      monthlyBudget: (json['monthly_budget'] as num?)?.toDouble() ?? 0,
      members:
          (json['members'] as List<dynamic>).map((e) => e.toString()).toList(),
      memberNicknames: nicknames,
      expenses: (json['expenses'] as List<dynamic>? ?? const [])
          .map(
            (e) =>
                HouseholdExpense.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
