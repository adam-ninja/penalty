import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'services/db_service.dart';
import 'screens/welcome_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final db = DBService();

  await db.database;

  final users = await db.getAllUsers();
  final penalties = await db.getAllPenalties();

  if ((users.isEmpty) || (penalties.isEmpty)) {
    try {
      final usersCsv = await rootBundle.loadString('assets/data/users.csv');
      final tasksCsv = await rootBundle.loadString('assets/data/tasks.csv');

      await db.importUsersFromCsvString(usersCsv);
      await db.importPenaltiesFromCsvString(tasksCsv);

      await db.getAllUsers();
      await db.getAllPenalties();
    } catch (e) {
      debugPrint('Seed from assets failed: $e');
    }
  }

  runApp(AdmissionApp(dbService: db));
}

class AdmissionApp extends StatelessWidget {
  final DBService dbService;
  const AdmissionApp({super.key, required this.dbService});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Рулетка Пенальти',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue),
      home: WelcomeScreen(dbService: dbService),
    );
  }
}
