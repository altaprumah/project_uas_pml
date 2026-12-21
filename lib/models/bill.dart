// OWNER: Dimas
import 'bill_models.dart';
import 'bill_summary.dart';

class Bill {
  static const String syncSynced = 'synced';
  static const String syncPendingUpsert = 'pending_upsert';
  static const String syncPendingDelete = 'pending_delete';

  final String id;
  final String title;
  final String dateLabel;
  final List<String> participants;
  final List<ExpenseItem> expenses;
  final DateTime updatedAt;
  final bool isPublic;
  final bool deleted;
  final String? ownerUid;
  final String syncStatus;

  const Bill({
    required this.id,
    required this.title,
    required this.dateLabel,
    required this.participants,
    required this.expenses,
    required this.updatedAt,
    this.isPublic = false,
    this.deleted = false,
    this.ownerUid,
    this.syncStatus = syncPendingUpsert,
  });

  BillSummary toSummary() {
    return BillSummary(
      id: id,
      title: title,
      dateLabel: dateLabel,
    );
  }

  Bill copyWith({
    String? id,
    String? title,
    String? dateLabel,
    List<String>? participants,
    List<ExpenseItem>? expenses,
    DateTime? updatedAt,
    bool? isPublic,
    bool? deleted,
    Object? ownerUid = _unset,
    String? syncStatus,
  }) {
    return Bill(
      id: id ?? this.id,
      title: title ?? this.title,
      dateLabel: dateLabel ?? this.dateLabel,
      participants: participants ?? this.participants,
      expenses: expenses ?? this.expenses,
      updatedAt: updatedAt ?? this.updatedAt,
      isPublic: isPublic ?? this.isPublic,
      deleted: deleted ?? this.deleted,
      ownerUid: identical(ownerUid, _unset)
          ? this.ownerUid
          : ownerUid as String?,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'dateLabel': dateLabel,
      'participants': participants,
      'expenses': expenses
          .map(
            (e) => {
              'id': e.id,
              'title': e.title,
              'paidBy': e.paidBy,
              'amount': e.amount,
            },
          )
          .toList(),
      'updatedAt': updatedAt.toIso8601String(),
      'isPublic': isPublic,
      'deleted': deleted,
      'ownerUid': ownerUid,
      'syncStatus': syncStatus,
    };
  }

  factory Bill.fromJson(Map<String, dynamic> json) {
    final rawUpdatedAt = json['updatedAt'];
    final DateTime parsedUpdatedAt;
    if (rawUpdatedAt is int) {
      parsedUpdatedAt = DateTime.fromMillisecondsSinceEpoch(rawUpdatedAt);
    } else if (rawUpdatedAt is String) {
      parsedUpdatedAt = DateTime.parse(rawUpdatedAt);
    } else {
      throw FormatException('Format updatedAt tidak valid: $rawUpdatedAt');
    }

    final rawParticipants = json['participants'] as List<dynamic>? ?? const [];
    final rawExpenses = json['expenses'] as List<dynamic>? ?? const [];

    return Bill(
      id: json['id'] as String,
      title: json['title'] as String,
      dateLabel: json['dateLabel'] as String,
      participants: rawParticipants.map((e) => e as String).toList(),
      expenses: rawExpenses.map((e) {
        final map = e as Map<String, dynamic>;
        return ExpenseItem(
          id: map['id'] as String,
          title: map['title'] as String,
          paidBy: map['paidBy'] as String,
          amount: (map['amount'] as num).toInt(),
        );
      }).toList(),
      updatedAt: parsedUpdatedAt,
      isPublic: json['isPublic'] as bool? ?? false,
      deleted: json['deleted'] as bool? ?? false,
      ownerUid: json['ownerUid'] as String?,
      syncStatus: json['syncStatus'] as String? ?? syncPendingUpsert,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Bill &&
        other.id == id &&
        other.title == title &&
        other.dateLabel == dateLabel &&
        _stringListEquals(other.participants, participants) &&
        _expenseListEquals(other.expenses, expenses) &&
        other.updatedAt.millisecondsSinceEpoch ==
            updatedAt.millisecondsSinceEpoch &&
        other.isPublic == isPublic &&
        other.deleted == deleted &&
        other.ownerUid == ownerUid &&
        other.syncStatus == syncStatus;
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        dateLabel,
        Object.hashAll(participants),
        Object.hashAll(
          expenses.map((e) => Object.hash(e.id, e.title, e.paidBy, e.amount)),
        ),
        updatedAt.millisecondsSinceEpoch,
        isPublic,
        deleted,
        ownerUid,
        syncStatus,
      );
}

const Object _unset = Object();

bool _stringListEquals(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _expenseListEquals(List<ExpenseItem> a, List<ExpenseItem> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i].id != b[i].id ||
        a[i].title != b[i].title ||
        a[i].paidBy != b[i].paidBy ||
        a[i].amount != b[i].amount) {
      return false;
    }
  }
  return true;
}
