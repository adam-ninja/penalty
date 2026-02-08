// lib/services/data_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart' show rootBundle, ByteData;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import '../models/user.dart';
import '../models/penalty.dart';

class DataService {
  List<User> users = [];
  List<Penalty> penalties = [];
  List<Map<String, dynamic>> history = [];

  static const _kUsersKey = 'rp_users_v2';
  static const _kPenaltiesKey = 'rp_penalties_v2';
  static const _kHistoryKey = 'rp_history_v2';

  Future<void> loadDataFromAssets() async {
    final prefs = await SharedPreferences.getInstance();

    final su = prefs.getString(_kUsersKey);
    final sp = prefs.getString(_kPenaltiesKey);
    final sh = prefs.getString(_kHistoryKey);

    if (su != null) {
      try {
        users = (jsonDecode(su) as List)
            .map((e) => User.fromMap(Map<String, dynamic>.from(e)))
            .toList();
      } catch (_) {
        users = [];
      }
    } else {
      await _loadUsersCsv();
    }

    if (sp != null) {
      try {
        penalties = (jsonDecode(sp) as List)
            .map((e) => Penalty.fromMap(Map<String, dynamic>.from(e)))
            .toList();
      } catch (_) {
        penalties = [];
      }
    } else {
      await _loadPenaltiesCsv();
    }

    if (sh != null) {
      try {
        history = List<Map<String, dynamic>>.from(jsonDecode(sh));
      } catch (_) {
        history = [];
      }
    } else {
      history = [];
    }
  }

  Future<void> _loadUsersCsv() async {
    try {
      final csv = await rootBundle.loadString('assets/data/users.csv');
      users = _parseCsv(csv).map((m) => User.fromMap(m)).toList();
      await _saveUsers();
    } catch (_) {
      users = [];
    }
  }

  Future<void> _loadPenaltiesCsv() async {
    try {
      final csv = await rootBundle.loadString('assets/data/tasks.csv');
      penalties = _parseCsv(csv).map((m) => Penalty.fromMap(m)).toList();
      await _savePenalties();
    } catch (_) {
      penalties = [];
    }
  }

  List<Map<String, String>> _parseCsv(String csvData) {
    final lines = LineSplitter().convert(csvData.trim());
    if (lines.isEmpty) return [];
    final headers = lines.first.split(',').map((h) => h.trim()).toList();
    final rows = <Map<String, String>>[];
    for (var i = 1; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;
      final parts = _splitCsvLine(line);
      final m = <String, String>{};
      for (int j = 0; j < headers.length; j++) {
        m[headers[j]] = parts.length > j ? parts[j].trim() : '';
      }
      rows.add(m);
    }
    return rows;
  }

  List<String> _splitCsvLine(String line) {
    final result = <String>[];
    final sb = StringBuffer();
    bool inQuotes = false;
    for (int i = 0; i < line.length; i++) {
      final ch = line[i];
      if (ch == '"' && (i == 0 || line[i - 1] != '\\')) {
        inQuotes = !inQuotes;
        continue;
      }
      if (ch == ',' && !inQuotes) {
        result.add(sb.toString());
        sb.clear();
        continue;
      }
      sb.write(ch);
    }
    result.add(sb.toString());
    return result;
  }

  Future<void> addUser(User u) async {
    users.add(u);
    await _saveUsers();
  }

  Future<void> removeUser(String id) async {
    users.removeWhere((u) => u.id == id);
    await _saveUsers();
  }

  Future<void> addPenalty(Penalty p) async {
    penalties.add(p);
    await _savePenalties();
  }

  Future<void> removePenalty(String id) async {
    penalties.removeWhere((p) => p.id == id);
    await _savePenalties();
  }

  Future<void> _saveUsers() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString(
      _kUsersKey,
      jsonEncode(users.map((u) => u.toMap()).toList()),
    );
  }

  Future<void> _savePenalties() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString(
      _kPenaltiesKey,
      jsonEncode(penalties.map((p) => p.toMap()).toList()),
    );
  }

  Future<void> addHistoryEntry({
    required User user,
    required Penalty penalty,
  }) async {
    final entry = {
      'time': DateTime.now().toIso8601String(),
      'user': user.toMap(),
      'penalty': penalty.toMap(),
    };
    history.insert(0, entry);
    final prefs = await SharedPreferences.getInstance();
    prefs.setString(_kHistoryKey, jsonEncode(history));
  }

  Future<void> clearHistory() async {
    history.clear();
    final prefs = await SharedPreferences.getInstance();
    prefs.remove(_kHistoryKey);
  }

  User findUser(String nickname) {
    final nick = nickname.trim().toLowerCase();
    try {
      return users.firstWhere((u) => u.nickname.toLowerCase() == nick);
    } catch (_) {
      return User(
        id: 'local_${DateTime.now().millisecondsSinceEpoch}',
        nickname: nickname,
        gender: null,
      );
    }
  }

  Future<void> importUsersFromCsvFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );
    if (result == null || result.files.single.path == null) return;
    final file = File(result.files.single.path!);
    final content = await file.readAsString();
    await importUsersFromCsvString(content);
  }

  Future<void> importPenaltiesFromCsvFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );
    if (result == null || result.files.single.path == null) return;
    final file = File(result.files.single.path!);
    final content = await file.readAsString();
    await importPenaltiesFromCsvString(content);
  }

  Future<void> importUsersFromCsvString(String csvContent) async {
    final rows = _parseCsv(csvContent);
    int added = 0;
    for (final r in rows) {
      final nick = r.containsKey('nickname')
          ? r['nickname']!.trim()
          : (r.values.isNotEmpty ? r.values.first.trim() : '');
      final genderRaw = r.containsKey('gender')
          ? r['gender']!.trim().toLowerCase()
          : null;
      final gender =
          (genderRaw == 'male' || genderRaw == 'm' || genderRaw == 'м')
          ? 'male'
          : (genderRaw == 'female' || genderRaw == 'f' || genderRaw == 'ж'
                ? 'female'
                : null);
      if (nick.isEmpty) continue;

      final exists = users.any(
        (u) => u.nickname.toLowerCase() == nick.toLowerCase(),
      );
      if (exists) continue;
      final u = User(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        nickname: nick,
        gender: gender,
      );
      users.add(u);
      added++;
    }
    await _saveUsers();
  }

  Future<void> importPenaltiesFromCsvString(String csvContent) async {
    final rows = _parseCsv(csvContent);
    int added = 0;
    for (final r in rows) {
      String text = '';
      String? gr;
      if (r.containsKey('text')) {
        text = r['text']!.trim();
      } else if (r.containsKey('task')) {
        text = r['task']!.trim();
      } else if (r.values.isNotEmpty) {
        text = r.values.first.trim();
      }
      if (r.containsKey('gender_restriction')) {
        gr = r['gender_restriction']!.trim().toLowerCase();
      } else if (r.containsKey('gender')) {
        final v = r['gender']!.trim().toLowerCase();
        if (v == 'male' || v == 'm' || v == 'м')
          gr = 'male_only';
        else if (v == 'female' || v == 'f' || v == 'ж')
          gr = 'female_only';
        else
          gr = 'none';
      }
      if (text.isEmpty) continue;
      final p = Penalty(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        text: text,
        genderRestriction: gr ?? 'none',
      );
      penalties.add(p);
      added++;
    }
    await _savePenalties();
  }
}
