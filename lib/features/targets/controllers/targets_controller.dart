import 'package:flutter/foundation.dart';

import '../../../core/models/saved_target.dart';
import '../../../core/services/targets_service.dart';
import '../../../core/utils/phone_number_utils.dart';

/// Manages saved speed-dial targets on-device.
class TargetsController extends ChangeNotifier {
  TargetsController(this._service);

  final TargetsService _service;
  List<SavedTarget> _targets = [];

  List<SavedTarget> get targets => List.unmodifiable(_sorted(_targets));

  Future<void> load() async {
    _targets = await _service.load();
    notifyListeners();
  }

  SavedTarget? findByNumber(String rawNumber) {
    final normalized = normalizePhoneNumber(rawNumber);
    if (normalized == null) return null;
    for (final target in _targets) {
      if (target.number == normalized) return target;
    }
    return null;
  }

  Future<void> addOrUpdate({
    String? id,
    required String name,
    required String number,
    String note = '',
    String? presetId,
    bool pinned = false,
  }) async {
    final normalized = normalizePhoneNumber(number);
    if (normalized == null) return;

    final trimmedName = name.trim().isEmpty ? normalized : name.trim();
    final existingIndex = id == null
        ? -1
        : _targets.indexWhere((t) => t.id == id);

    if (existingIndex >= 0) {
      _targets[existingIndex] = _targets[existingIndex].copyWith(
        name: trimmedName,
        number: normalized,
        note: note.trim(),
        presetId: () => presetId,
        pinned: pinned,
      );
    } else {
      final created = SavedTarget(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: trimmedName,
        number: normalized,
        note: note.trim(),
        presetId: presetId,
        pinned: pinned,
        createdAt: DateTime.now(),
      );
      _targets = [created, ..._targets].take(TargetsService.maxTargets).toList();
    }
    notifyListeners();
    await _service.save(_targets);
  }

  Future<void> togglePin(String id) async {
    final index = _targets.indexWhere((t) => t.id == id);
    if (index < 0) return;
    _targets[index] = _targets[index].copyWith(pinned: !_targets[index].pinned);
    notifyListeners();
    await _service.save(_targets);
  }

  Future<void> remove(String id) async {
    _targets = _targets.where((t) => t.id != id).toList();
    notifyListeners();
    await _service.save(_targets);
  }

  Future<void> clear() async {
    _targets = [];
    notifyListeners();
    await _service.clear();
  }

  List<SavedTarget> _sorted(List<SavedTarget> input) {
    final copy = [...input];
    copy.sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.createdAt.compareTo(a.createdAt);
    });
    return copy;
  }
}
