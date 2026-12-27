import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/rules/racial_abilities_catalog.dart';
import '../models/rules/rules.dart';
import '../services/rules_repository.dart';

/// Provides the singleton [RulesRepository] backed by Flutter's `rootBundle`.
final rulesRepositoryProvider = Provider<RulesRepository>((ref) {
  return RulesRepository();
});

/// Asynchronously loads and exposes all AD&D 2e JSON rule tables,
/// including the racial abilities JSON catalog.
final rulesBundleProvider = FutureProvider<RulesBundle>((ref) async {
  final repository = ref.watch(rulesRepositoryProvider);
  final bundle = await repository.loadAll();
  await RacialAbilitiesCatalog.loadFromAsset(
    bundle: repository.bundle,
    forceReload: true,
  );
  return bundle;
});