import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/game/presentation/home_screen.dart';

void main() {
  runApp(const FocusGridApp());
}

class FocusGridApp extends StatelessWidget {
  const FocusGridApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FocusGrid',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: const HomeScreen(),
    );
  }
}
