import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../text/labels.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/pending_pill.dart';

class ConfirmationsTab extends StatelessWidget {
  const ConfirmationsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Za potvrdu'), centerTitle: false),
      body: BlocBuilder<AscentsBloc, AscentsState>(
        builder: (context, state) {
          if (state is! AscentsLoaded) {
            return const Center(child: CircularProgressIndicator());
          }

          // Ko potvrdjuje je onaj ko je prijavljen na ovom telefonu, a ne
          // korisnik iz pocetnih podataka: isto pravilo vazi i na serveru.
          final me = context.read<AscentsBloc>().currentUser;
          final waiting = state.ascents.where((a) => a.status is Proposed).toList();
          if (waiting.isEmpty) {
            return const Center(child: Text('Nema predloga koji cekaju potvrdu.'));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: waiting.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final ascent = waiting[index];
              final peak = state.peakOf(ascent);
              final proposed = ascent.status as Proposed;
              final isAuthor = ascent.authorId == me.id;
              final already = proposed.confirmedBy.contains(me.id);
              final pending = state.isWaiting(ascent.id);

              return Card(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(peak?.name ?? 'Nepoznat vrh', style: Theme.of(context).textTheme.titleMedium),
                          ),
                          if (pending) const PendingPill(),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${ascent.title.text} · ${kilometers(ascent.distanceKm)} · '
                            '${proposed.confirmedBy.length}/$requiredConfirmations potvrde',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          OutlinedButton(
                            onPressed: () => context.push('/ascent/${ascent.id.value}'),
                            child: const Text('Vidi'),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton(
                              onPressed: (isAuthor || already || pending)
                                  ? null
                                  : () async {
                                final ok = await confirmAction(
                                  context,
                                  title: 'Potvrditi stazu?',
                                  text: 'Potvrdu ne mozete da povucete. Bez mreze se cuva na telefonu '
                                      'i salje kada se veza vrati.',
                                  action: 'Potvrdi',
                                );
                                if (!ok || !context.mounted) return;
                                context.read<AscentsBloc>().add(AscentConfirmed(ascent.id));
                              },
                              child: Text(
                                isAuthor
                                    ? 'Vasa staza'
                                    : already
                                    ? 'Potvrdjeno'
                                    : pending
                                    ? 'Ceka slanje'
                                    : 'Potvrdi',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
