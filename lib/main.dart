import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/save_manager.dart';
import 'ui/main_menu.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  await SaveManager.instance.load();
  runApp(const MemeBrawlApp());
}

class MemeBrawlApp extends StatelessWidget {
  const MemeBrawlApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MEME BRAWL',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFFFF4D8D),
      ),
      home: const MainMenu(),
    );
  }
}