import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/game/presentation/home_screen.dart';
import 'features/stats/data/shared_prefs_best_times_repository.dart';
import 'features/stats/domain/best_times_repository.dart';

void main() {
  runApp(FocusGridApp(bestTimesRepository: SharedPrefsBestTimesRepository()));
}

class FocusGridApp extends StatelessWidget {
  final BestTimesRepository? bestTimesRepository;

  const FocusGridApp({super.key, this.bestTimesRepository});

  @override
  Widget build(BuildContext context) {
    final repository = bestTimesRepository ?? SharedPrefsBestTimesRepository();

    return MaterialApp(
      title: 'FocusGrid',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: HomeScreen(bestTimesRepository: repository),
    );
  }
}
