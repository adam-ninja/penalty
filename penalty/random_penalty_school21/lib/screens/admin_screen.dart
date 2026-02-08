import 'package:flutter/material.dart';
import '../services/db_service.dart';
import '../models/user.dart';
import '../models/penalty.dart';

class AdminScreen extends StatefulWidget {
  final DBService dbService;
  const AdminScreen({super.key, required this.dbService});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final tUser = TextEditingController();
  final tPenalty = TextEditingController();
  String penaltyGender = 'none';
  List<User> users = [];
  List<Penalty> penalties = [];
  List<Map<String, dynamic>> history = [];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    users = await widget.dbService.getAllUsers();
    penalties = await widget.dbService.getAllPenalties();
    history = await widget.dbService
        .getAllHistory(); // adding this shit(method) below if needed
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Panel'),
        backgroundColor: Colors.black,
      ),
      backgroundColor: Colors.black,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                ElevatedButton.icon(
                  onPressed: () async {
                    final res = await widget.dbService.importUsersFromCsvFile();
                    await _reload();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Users: added ${res['added']}, errors ${res['errors']}',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Импорт Users CSV'),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: () async {
                    final res = await widget.dbService
                        .importPenaltiesFromCsvFile();
                    await _reload();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Penalties: added ${res['added']}, errors ${res['errors']}',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Импорт Penalties CSV'),
                ),
              ],
            ),

            const SizedBox(height: 16),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Добавить пользователя',
                style: TextStyle(color: Colors.white),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: tUser,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'Никнейм',
                filled: true,
                fillColor: Colors.white10,
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () async {
                await _addUser();
              },
              child: const Text('Добавить пользователя'),
            ),

            const Divider(color: Colors.white24),

            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Добавить отработку',
                style: TextStyle(color: Colors.white),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: tPenalty,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'Текст задания',
                filled: true,
                fillColor: Colors.white10,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButton<String>(
              value: penaltyGender,
              dropdownColor: Colors.black,
              items: const [
                DropdownMenuItem(value: 'none', child: Text('Не важно')),
                DropdownMenuItem(
                  value: 'male_only',
                  child: Text('Только парни'),
                ),
                DropdownMenuItem(
                  value: 'female_only',
                  child: Text('Только девушки'),
                ),
              ],
              onChanged: (v) => setState(() => penaltyGender = v ?? 'none'),
            ),
            ElevatedButton(
              onPressed: () async {
                await _addPenalty();
              },
              child: const Text('Добавить отработку'),
            ),

            const Divider(color: Colors.white24),

            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Пользователи',
                style: TextStyle(color: Colors.white),
              ),
            ),
            ...users.map(
              (u) => ListTile(
                title: Text(
                  u.nickname,
                  style: const TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  u.gender ?? 'unknown',
                  style: const TextStyle(color: Colors.white54),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.redAccent),
                  onPressed: () async {
                    await widget.dbService.removeUser(u.id);
                    await _reload();
                  },
                ),
              ),
            ),

            const Divider(color: Colors.white24),

            const Align(
              alignment: Alignment.centerLeft,
              child: Text('Отработки', style: TextStyle(color: Colors.white)),
            ),
            ...penalties.map(
              (p) => ListTile(
                title: Text(
                  p.text,
                  style: const TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  p.genderRestriction ?? 'none',
                  style: const TextStyle(color: Colors.white54),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.redAccent),
                  onPressed: () async {
                    await widget.dbService.removePenalty(p.id);
                    await _reload();
                  },
                ),
              ),
            ),

            const Divider(color: Colors.white24),

            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'История (последние)',
                style: TextStyle(color: Colors.white),
              ),
            ),
            ...history.map((h) {
              final u = User.fromMap(Map<String, dynamic>.from(h['user']));
              final p = Penalty.fromMap(
                Map<String, dynamic>.from(h['penalty']),
              );
              return ListTile(
                title: Text(
                  '${u.nickname} — ${p.text}',
                  style: const TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  h['time'] ?? '',
                  style: const TextStyle(color: Colors.white54),
                ),
              );
            }),

            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                await widget.dbService.clearHistory();
                await _reload();
              },
              child: const Text('Очистить историю'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addUser() async {
    final nick = tUser.text.trim();
    if (nick.isEmpty) return;
    final u = User(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      nickname: nick,
      gender: null,
    );
    await widget.dbService.insertOrReplaceUser(u);
    tUser.clear();
    await _reload();
  }

  Future<void> _addPenalty() async {
    final text = tPenalty.text.trim();
    if (text.isEmpty) return;
    final p = Penalty(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: text,
      genderRestriction: penaltyGender,
    );
    await widget.dbService.insertOrReplacePenalty(p);
    tPenalty.clear();
    await _reload();
  }
}
