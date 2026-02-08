import 'package:flutter/material.dart';
// import 'package:flutter_svg/flutter_svg.dart';
import '../services/db_service.dart';
import '../models/user.dart';
// import '../models/penalty.dart';
import 'roulette_screen.dart';
import 'admin_screen.dart';

class WelcomeScreen extends StatefulWidget {
  final DBService dbService;
  const WelcomeScreen({super.key, required this.dbService});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final TextEditingController nameCtrl = TextEditingController();
  int logoTaps = 0;
  bool _loading = false;

  void _tryOpenAdmin() {
    logoTaps++;
    if (logoTaps >= 3) {
      showDialog(
        context: context,
        builder: (_) => _AdminPinDialog(dbService: widget.dbService),
      );
      logoTaps = 0;
    }
  }

  Future<void> _start() async {
    final nick = nameCtrl.text.trim();
    if (nick.isEmpty) return;

    setState(() => _loading = true);

    User? user = await widget.dbService.getUserByNickname(nick);
    if (user == null) {
      user = User(
        id: 'local_${DateTime.now().millisecondsSinceEpoch}',
        nickname: nick,
        gender: null,
      );
    }

    final all = await widget.dbService.getAllPenalties();
    final filtered = (user.gender == null)
        ? all
        : all.where((p) {
            final gr = p.genderRestriction;
            if (gr == null || gr == 'none' || gr.isEmpty) return true;
            if (gr == 'male_only' && user!.gender == 'male') return true;
            if (gr == 'female_only' && user!.gender == 'female') return true;
            return false;
          }).toList();

    setState(() => _loading = false);

    if (filtered.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Нет подходящих отработок для этого пользователя.'),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RouletteScreen(user: user!, penalties: filtered),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: _tryOpenAdmin,
                  child: Image.asset(
                    'assets/images/logo.png',
                    width: 120,
                    height: 120,
                    fit: BoxFit.contain,
                  ),
                ),

                // GestureDetector(
                //   onTap: _tryOpenAdmin,
                //   child: const Text(
                //     '21',
                //     style: TextStyle(
                //       fontSize: 48,
                //       color: Color(0xFF00FFC3),
                //       fontWeight: FontWeight.bold,
                //     ),
                //   ),
                // ),
                const SizedBox(height: 32),
                const Text(
                  'Введите ник',
                  style: TextStyle(color: Colors.white70, fontSize: 18),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white10,
                    hintText: 'например: sadelore',
                    hintStyle: const TextStyle(color: Colors.white30),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                _loading
                    ? const CircularProgressIndicator()
                    : ElevatedButton(
                        onPressed: _start,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00FFC3),
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 36,
                            vertical: 14,
                          ),
                        ),
                        child: const Text(
                          'СТАРТ',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                const SizedBox(height: 10),
                // const Text(
                //   'Нажми га логотип 3 раза → Admin',
                //   style: TextStyle(color: Colors.white24, fontSize: 12),
                // ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminPinDialog extends StatefulWidget {
  final DBService dbService;
  const _AdminPinDialog({required this.dbService});

  @override
  State<_AdminPinDialog> createState() => _AdminPinDialogState();
}

class _AdminPinDialogState extends State<_AdminPinDialog> {
  final TextEditingController pinCtrl = TextEditingController();
  static const _correctPin = '21';

  void _tryPin() {
    if (pinCtrl.text == _correctPin) {
      Navigator.pop(context);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AdminScreen(dbService: widget.dbService),
        ),
      );
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Неверный пароль')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.black,
      title: const Text(
        'Admin password',
        style: TextStyle(color: Colors.white),
      ),
      content: TextField(
        controller: pinCtrl,
        style: const TextStyle(color: Colors.white),
        keyboardType: TextInputType.number,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        ElevatedButton(onPressed: _tryPin, child: const Text('Войти')),
      ],
    );
  }
}
