import 'package:flutter/material.dart';

/// Oznaka da je izmena sacuvana na telefonu, ali jos nije stigla na server.
class PendingPill extends StatelessWidget {
  const PendingPill({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: 'Sacuvano na ovom telefonu. Salje se cim veza postoji.',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: colors.tertiaryContainer,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.schedule, size: 13, color: colors.onTertiaryContainer),
            const SizedBox(width: 4),
            Text(
              'ceka slanje',
              style: TextStyle(fontSize: 11, color: colors.onTertiaryContainer, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
