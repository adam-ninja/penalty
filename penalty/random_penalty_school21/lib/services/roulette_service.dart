// lib/services/roulette_service.dart
import 'dart:math';
import '../models/user.dart';
import '../models/penalty.dart';

class RouletteService {
  static final List<String> _recentIds = [];

  static const int _recentMax = 15;

  Penalty spin(User user, List<Penalty> allPenalties) {
    final allowed = allPenalties.where((p) {
      final gr = p.genderRestriction;
      if (gr == null || gr.isEmpty || gr == 'none') return true;
      if (gr == 'male_only' && user.gender == 'male') return true;
      if (gr == 'female_only' && user.gender == 'female') return true;
      return false;
    }).toList();

    if (allowed.isEmpty) {
      throw Exception(
        'Нет доступных отработок для пользователя с данным полом.',
      );
    }

    allowed.shuffle(Random());

    for (final p in allowed) {
      if (!_recentIds.contains(p.id)) {
        _pushRecent(p.id);
        return p;
      }
    }

    final chosen = allowed[Random().nextInt(allowed.length)];
    _pushRecent(chosen.id);
    return chosen;
  }

  void _pushRecent(String id) {
    _recentIds.add(id);
    if (_recentIds.length > _recentMax) {
      _recentIds.removeRange(0, _recentIds.length - _recentMax);
    }
  }

  static void clearRecentHistory() {
    _recentIds.clear();
  }
}
