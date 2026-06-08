import 'package:flutter/material.dart';

import '../../domain/entities/enums.dart';

class ProjectStatusChip extends StatelessWidget {
  const ProjectStatusChip({
    super.key,
    required this.status,
    this.dense = false,
  });

  final ProjectStatus status;
  final bool dense;

  Color _background(ColorScheme scheme) => switch (status) {
        ProjectStatus.draft => scheme.surfaceContainerHighest,
        ProjectStatus.designed => scheme.primaryContainer,
        ProjectStatus.quoted => scheme.tertiaryContainer,
        ProjectStatus.ordered => scheme.secondaryContainer,
      };

  Color _foreground(ColorScheme scheme) => switch (status) {
        ProjectStatus.draft => scheme.onSurfaceVariant,
        ProjectStatus.designed => scheme.onPrimaryContainer,
        ProjectStatus.quoted => scheme.onTertiaryContainer,
        ProjectStatus.ordered => scheme.onSecondaryContainer,
      };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Chip(
      label: Text(status.label),
      labelStyle: TextStyle(
        fontSize: dense ? 11 : 12,
        color: _foreground(scheme),
        fontWeight: FontWeight.w500,
      ),
      visualDensity: dense ? VisualDensity.compact : VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      backgroundColor: _background(scheme),
      side: BorderSide.none,
      padding: dense ? const EdgeInsets.symmetric(horizontal: 4) : null,
    );
  }
}
