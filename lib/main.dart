import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/session.dart';
import 'core/theme.dart';
import 'shell/main_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final session = Session();
  await session.restore();
  runApp(PungutApp(session: session));
}

class PungutApp extends StatelessWidget {
  const PungutApp({super.key, required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: session,
      child: MaterialApp(
        title: 'PUNGUT',
        debugShowCheckedModeBanner: false,
        theme: buildPungutTheme(),
        home: const MainShell(),
      ),
    );
  }
}
