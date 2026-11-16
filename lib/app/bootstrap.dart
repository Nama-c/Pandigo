import 'package:flutter/widgets.dart';

import 'app.dart';

/// Point d'entrée de l'initialisation.
///
/// Les étapes suivantes y ajouteront l'ouverture de la base, le journal local,
/// la purge de la corbeille et la lecture des réglages (ARCHITECTURE.md §3).
void bootstrap() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PandigoApp());
}
