import 'package:blocs/blocs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ui_text/ui_text.dart';

/// Backoffice po zadatku radi uz mrežu, ali kada veze nema to mora da kaže.
///
/// Traka se pojavljuje tek kada osvežavanje ne uspe: podaci na ekranu su tada
/// stari, pa moderator vidi od kada i zašto, i može odmah da pokuša ponovo.
class ConnectionLamp extends StatelessWidget {
  const ConnectionLamp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AscentsBloc, AscentsState>(
      builder: (context, state) {
        if (state is! AscentsLoaded) return const SizedBox.shrink();
        final failure = state.refreshFailure;
        if (failure == null) return const SizedBox.shrink();

        final colors = Theme.of(context).colorScheme;
        final refreshedAt = state.refreshedAt;
        final since = refreshedAt == null
            ? ''
            : ' · poslednja veza ${refreshedAt.toLocal().hour.toString().padLeft(2, '0')}'
            ':${refreshedAt.toLocal().minute.toString().padLeft(2, '0')}';

        return Material(
          color: colors.errorContainer,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Icon(Icons.cloud_off_outlined, size: 18, color: colors.onErrorContainer),
                const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      '${failureMessage(failure)} Prikazani su poslednji podaci$since.',
                      style: TextStyle(color: colors.onErrorContainer),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => context.read<AscentsBloc>().add(const AscentsRefreshRequested()),
                  child: const Text('Pokušaj ponovo'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
