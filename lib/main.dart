import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'screens/lock_screen.dart';
import 'services/vault.dart';
import 'theme.dart';
import 'vault_scope.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(CerbereApp(vault: Vault()));
}

class CerbereApp extends StatefulWidget {
  const CerbereApp({super.key, required this.vault});

  final Vault vault;

  @override
  State<CerbereApp> createState() => _CerbereAppState();
}

class _CerbereAppState extends State<CerbereApp> with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  DateTime? _enArrierePlanDepuis;
  bool _etaitDeverrouille = false;

  Vault get _vault => widget.vault;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _vault.addListener(_quandLeCoffreChange);
    _vault.charger();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _vault.removeListener(_quandLeCoffreChange);
    super.dispose();
  }

  /// Quand l'app se verrouille, on ferme tous les écrans ouverts
  /// (paramètres, ajout de compte...) pour ne rien laisser derrière l'écran
  /// de verrouillage.
  void _quandLeCoffreChange() {
    if (_etaitDeverrouille && !_vault.deverrouille) {
      _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    }
    _etaitDeverrouille = _vault.deverrouille;
  }

  /// Verrouillage automatique quand l'app passe en arrière-plan.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _enArrierePlanDepuis ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final depuis = _enArrierePlanDepuis;
      _enArrierePlanDepuis = null;
      if (depuis == null || _vault.pauseVerrouillageAuto > 0) return;
      final absence = DateTime.now().difference(depuis).inSeconds;
      if (absence >= _vault.settings.verrouillageAutoSecondes) {
        _vault.verrouiller(automatique: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return VaultScope(
      vault: _vault,
      child: MaterialApp(
        title: 'Cerbère',
        navigatorKey: _navigatorKey,
        debugShowCheckedModeBanner: false,
        theme: CerbereTheme.theme,
        home: const _Racine(),
      ),
    );
  }
}

/// Choisit l'écran à afficher selon l'état du coffre.
class _Racine extends StatelessWidget {
  const _Racine();

  @override
  Widget build(BuildContext context) {
    final vault = VaultScope.of(context);
    if (!vault.charge) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (!vault.aUnPin) return const LockScreen(creation: true);
    if (!vault.deverrouille) return const LockScreen(creation: false);
    return const HomeScreen();
  }
}
