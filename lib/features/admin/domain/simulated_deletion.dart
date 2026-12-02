class SimulatedRow {
  const SimulatedRow({required this.id, required this.simulated});

  final String id;
  final bool simulated;
}

/// Selection and deletion stay inside generated records.
class SimulatedDeletion {
  static Set<String> selectAll(Iterable<SimulatedRow> rows) {
    return {
      for (final row in rows)
        if (row.simulated && row.id.isNotEmpty) row.id,
    };
  }

  /// Throws when any selected id is missing or is a genuine listing.
  static List<String> idsForDeletion({
    required Iterable<SimulatedRow> rows,
    required Set<String> selected,
  }) {
    final simulated = selectAll(rows);
    if (selected.isEmpty || selected.any((id) => !simulated.contains(id))) {
      throw StateError('not_simulated_listing');
    }
    return selected.toList();
  }
}
