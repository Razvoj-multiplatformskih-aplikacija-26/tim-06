import 'package:blocs/blocs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ui_text/ui_text.dart';

import '../text/labels.dart';

/// Stanje veze i vreme poslednjeg uspesnog osvezavanja, uvek na ekranu.
///
/// Podaci na ekranu su iz lokalne baze, pa mogu da budu stari. Ova traka je
/// jedino mesto koje korisniku kaze koliko su stari i zasto: bez nje bi
/// planinar u planini mislio da gleda ono sto je na serveru.
class ConnectionLamp extends StatelessWidget {
  const ConnectionLamp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AscentsBloc, AscentsState>(
      builder: (context, state) {
        if (state is! AscentsLoaded) return const SizedBox.shrink();

        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        final failure = state.refreshFailure;
        final online = failure == null;
        final refreshedAt = state.refreshedAt;

        final label = switch ((online, refreshedAt)) {
          (true, _) => 'Na mrezi',
          (false, final DateTime at) => 'Van mreze · poslednja veza ${clockTime(at)}',
          (false, _) => 'Van mreze',
        };
        final waiting = state.pending.length;

        return Material(
          color: online ? colors.secondaryContainer : colors.errorContainer,
          child: InkWell(
            onTap: () => context.read<AscentsBloc>().add(const AscentsRefreshRequested()),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    online ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
                    size: 18,
                    color: online ? colors.onSecondaryContainer : colors.onErrorContainer,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        label,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: online ? colors.onSecondaryContainer : colors.onErrorContainer,
                        ),
                      ),
                    ),
                  ),
                  if (waiting > 0) ...[
                    const SizedBox(width: 8),
                    Tooltip(
                      message: 'Izmene sacuvane na telefonu koje jos nisu stigle na server.',
                      child: Chip(
                        visualDensity: VisualDensity.compact,
                        avatar: const Icon(Icons.schedule, size: 16),
                        label: Text('$waiting ceka slanje'),
                      ),
                    ),
                  ],
                  if (!online) ...[
                    const SizedBox(width: 4),
                    Tooltip(
                      message: failureMessage(failure),
                      child: Icon(Icons.info_outline, size: 16, color: colors.onErrorContainer),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
