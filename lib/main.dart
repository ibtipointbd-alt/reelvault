import 'package:material_ui/material_ui.dart';

import 'data/local_store.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ReelVaultApp());
}

class ReelVaultApp extends StatefulWidget {
  const ReelVaultApp({super.key, this.store});

  final LocalStore? store;

  @override
  State<ReelVaultApp> createState() => _ReelVaultAppState();
}

class _ReelVaultAppState extends State<ReelVaultApp> {
  late final LocalStore _store;
  late final bool _ownsStore;

  @override
  void initState() {
    super.initState();
    _ownsStore = widget.store == null;
    _store = widget.store ?? LocalStore();
    if (_ownsStore) {
      _store.load();
    }
  }

  @override
  void dispose() {
    if (_ownsStore) {
      _store.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        return MaterialApp(
          title: 'ReelVault',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(
            preset: _store.preset,
            brightness: _store.isDark ? Brightness.dark : Brightness.light,
            roundness: _store.roundness,
          ),
          home: HomeScreen(store: _store),
        );
      },
    );
  }
}
