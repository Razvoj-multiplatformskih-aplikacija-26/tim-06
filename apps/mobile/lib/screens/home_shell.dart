import 'package:blocs/blocs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ui_text/ui_text.dart';

import '../text/domain_errors.dart';
import '../widgets/connection_lamp.dart';
import '../widgets/rejection_banner.dart';
import 'ascents_tab.dart';
import 'confirmations_tab.dart';
import 'my_ascents_tab.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _tabs = [
    (icon: Icons.terrain, label: 'Staze'),
    (icon: Icons.check_circle_outline, label: 'Potvrde'),
    (icon: Icons.person_outline, label: 'Moje'),
  ];

  @override
  Widget build(BuildContext context) {
    return BlocListener<AscentsBloc, AscentsState>(
      listenWhen: (previous, current) =>
      current is AscentsLoaded && (current.lastError != null || current.lastFailure != null),
      listener: (context, state) {
        final loaded = state as AscentsLoaded;
        // Dve razlicite stvari, dve razlicite poruke: pravilo je odbilo radnju,
        // ili se do servera nije stiglo.
        final error = loaded.lastError;
        final text = error != null ? messageFor(error) : failureMessage(loaded.lastFailure);
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(text)));
        context.read<AscentsBloc>().add(const AscentErrorCleared());
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Staze'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Ucitaj ponovo',
              onPressed: () => context.read<AscentsBloc>().add(const AscentsRefreshRequested()),
            ),
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Odjava',
              onPressed: () => _logOut(context),
            ),
          ],
        ),
        body: Column(
          children: [
            const ConnectionLamp(),
            const RejectionBanner(),
            Expanded(
              child: IndexedStack(
                index: _index,
                children: const [AscentsTab(), ConfirmationsTab(), MyAscentsTab()],
              ),
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (value) => setState(() => _index = value),
          destinations: [
            for (final tab in _tabs) NavigationDestination(icon: Icon(tab.icon), label: tab.label),
          ],
        ),
      ),
    );
  }

  /// Odjava ne brise red: izmene koje jos nisu stigle na server cekaju
  /// korisnika koji ih je napravio i ne salju se u ime onoga ko se sledeci
  /// prijavi. Zato odjava to kaze pre nego sto se desi.
  Future<void> _logOut(BuildContext context) async {
    final bloc = context.read<AscentsBloc>();
    final state = bloc.state;
    final waiting = state is AscentsLoaded ? state.pending.length : 0;
    final me = bloc.currentUser;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Odjaviti se?'),
        content: Text(
          waiting == 0
              ? 'Staze sa ovog telefona se brisu. Ponovo se ucitavaju pri sledecoj prijavi, uz mrezu.'
              : 'Neposlate izmene: $waiting. Ostaju na ovom telefonu i salju se kada se ponovo prijavi '
              '${me.username}; ne salju se u ime drugog korisnika.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Ostani prijavljen')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Odjavi se')),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    context.read<SessionBloc>().add(const SessionLogOutRequested());
  }
}
