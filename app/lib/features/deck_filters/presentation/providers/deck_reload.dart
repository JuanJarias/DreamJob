import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../swipes/presentation/providers/swipes_provider.dart';
import '../../domain/entities/deck_filters.dart';
import 'deck_filters_provider.dart';

/// Reloads the candidate deck applying the saved filters, when the filters
/// provider is registered in the widget tree.
Future<void> reloadCandidateDeck(
  BuildContext context, {
  bool refreshFilters = false,
}) async {
  final candidate = context.read<AuthProvider>().candidate;
  if (candidate == null) return;
  final swipes = context.read<SwipesProvider>();
  final filtersProvider = context.read<DeckFiltersProvider?>();

  var filters = DeckFilters.none;
  if (filtersProvider != null) {
    await filtersProvider.load(candidate.id, forceRefresh: refreshFilters);
    filters = filtersProvider.filtersFor(candidate);
  }

  await swipes.cargarDeckYSwipes(
    usuarioId: candidate.id,
    candidate: candidate,
    filters: filters,
  );
}
