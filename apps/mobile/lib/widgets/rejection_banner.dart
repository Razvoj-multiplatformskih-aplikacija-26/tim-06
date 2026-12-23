import 'package:blocs/blocs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../text/domain_errors.dart';
import '../text/labels.dart';

/// Obavestenje da server nije prihvatio izmenu koja je cekala u redu.
///
/// Stoji u tabeli reda, a ne u stanju ekrana, pa korisnik saznaje za odbijanje
/// i kada nije bio na tom ekranu i kada je aplikacija u medjuvremenu bila
/// ugasena. Nestaje tek kada klikne „U redu“.
class RejectionBanner extends StatelessWidget {
  const RejectionBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AscentsBloc, AscentsState>(
      builder: (context, state) {
        if (state is! AscentsLoaded) return const SizedBox.shrink();
        final rejection = state.rejection;
        if (rejection == null) return const SizedBox.shrink();

        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        final ascent = state.ascentOf(rejection.ascentId);
        final title = ascent?.title.text ?? rejection.ascentId.value;
        final error = rejection.error;
        final why = error == null ? rejection.title : messageFor(error);

        return Material(
          color: colors.errorContainer,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.report_outlined, size: 20, color: colors.onErrorContainer),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Server nije prihvatio izmenu „${changeLabel(rejection.kind)}“ '
                            '($title, zabelezeno u ${clockTime(rejection.recordedAt)}).',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onErrorContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$why Prikazano je stanje sa servera.',
                        style: theme.textTheme.bodySmall?.copyWith(color: colors.onErrorContainer),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => context.read<AscentsBloc>().add(AscentRejectionDismissed(rejection.id)),
                  child: const Text('U redu'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
