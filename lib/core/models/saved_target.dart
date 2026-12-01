/// A user-saved speed-dial target stored strictly on-device.
class SavedTarget {
  const SavedTarget({
    required this.id,
    required this.name,
    required this.number,
    this.note = '',
    this.presetId,
    this.pinned = false,
    required this.createdAt,
  });

  final String id;
  final String name;

  /// Canonical E.164 phone number.
  final String number;
  final String note;

  /// Optional preferred built-in [CallingPreset.id].
  final String? presetId;
  final bool pinned;
  final DateTime createdAt;

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '#';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  SavedTarget copyWith({
    String? name,
    String? number,
    String? note,
    String? Function()? presetId,
    bool? pinned,
  }) {
    return SavedTarget(
      id: id,
      name: name ?? this.name,
      number: number ?? this.number,
      note: note ?? this.note,
      presetId: presetId != null ? presetId() : this.presetId,
      pinned: pinned ?? this.pinned,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'number': number,
    'note': note,
    'presetId': presetId,
    'pinned': pinned,
    'createdAt': createdAt.millisecondsSinceEpoch,
  };

  factory SavedTarget.fromJson(Map<String, dynamic> json) {
    return SavedTarget(
      id: json['id'] as String,
      name: json['name'] as String,
      number: json['number'] as String,
      note: json['note'] as String? ?? '',
      presetId: json['presetId'] as String?,
      pinned: json['pinned'] as bool? ?? false,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (json['createdAt'] as int?) ?? 0,
      ),
    );
  }
}
