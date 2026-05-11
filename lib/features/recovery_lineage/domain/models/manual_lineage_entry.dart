enum ManualPlacement { ancestor, sponsee, sibling }

class ManualLineageEntry {
  ManualLineageEntry({
    required this.id,
    required this.displayName,
    required this.placement,
    required this.roleLabel,
  });

  final String id;
  final String displayName;
  final ManualPlacement placement;
  final String roleLabel;
}
