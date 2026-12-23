import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:use_cases/use_cases.dart';

import '../dependencies.dart';

/// „Izmeri visinu“: barometar telefona protiv visine vrha iz kataloga.
///
/// Dugme postoji samo kada staza ima poznat vrh (odluku donosi slucaj
/// koriscenja, ne ekran). Poruka zavisi od ishoda, a ne od platforme: ekran ne
/// zna da li je ispod Kotlin, rezervna Dart klasa ili nista.
class AltitudeButton extends StatelessWidget {
  const AltitudeButton({super.key, required this.peak});

  final Peak? peak;

  @override
  Widget build(BuildContext context) {
    final measureAltitude = context.read<AppDependencies>().measureAltitude;
    final summit = peak;
    if (summit == null || !measureAltitude.offersFor(summit)) return const SizedBox.shrink();

    return BlocProvider(
      create: (_) => AltitudeBloc(measureAltitude: measureAltitude),
      child: _AltitudeButton(peak: summit),
    );
  }
}

class _AltitudeButton extends StatelessWidget {
  const _AltitudeButton({required this.peak});

  final Peak peak;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AltitudeBloc, AltitudeState>(
      listener: (context, state) {
        final message = switch (state) {
          AltitudeFinished(:final check) => _noticeFor(check),
        // Poziv nije stigao do nativne strane: platforma koju pubspec
        // plugin-a ne navodi nema prijemnika na kanalu.
          AltitudeFailed() => 'Merenje nije uspelo: ova platforma nema vezu sa senzorom.',
          AltitudeIdle() || AltitudeMeasuring() => null,
        };
        if (message == null) return;
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(message)));
        context.read<AltitudeBloc>().add(const AltitudeNoticeShown());
      },
      builder: (context, state) {
        final measuring = state is AltitudeMeasuring;
        return OutlinedButton.icon(
          onPressed: measuring ? null : () => context.read<AltitudeBloc>().add(AltitudeRequested(peak)),
          icon: measuring
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.height),
          label: Text(measuring ? 'Merim...' : 'Izmeri visinu'),
        );
      },
    );
  }
}

String _noticeFor(SummitCheck check) {
  switch (check.reading.status) {
    case AltitudeStatus.notSupported:
      return 'Ovaj telefon nema barometar, pa visina ne moze da se izmeri.';
    case AltitudeStatus.unknown:
      return 'Merenje visine nije dostupno na ovoj platformi.';
    case AltitudeStatus.unavailable:
      return 'Barometar nije odgovorio. Probajte ponovo, na otvorenom.';
    case AltitudeStatus.measured:
      final altitude = check.reading.altitudeM;
      final difference = check.difference;
      if (altitude == null || difference == null) return 'Barometar nije dao visinu.';
      final where = '${check.peak.name}, ${check.peak.altitudeM} m';
      if (check.atSummit) {
        return 'Barometar: ${_meters(altitude)}. Na vrhu ste ($where).';
      }
      if (difference < 0) {
        return 'Barometar: ${_meters(altitude)}. Jos ${_meters(-difference)} do vrha ($where).';
      }
      return 'Barometar: ${_meters(altitude)}. ${_meters(difference)} iznad vrha ($where).';
  }
}

String _meters(double value) => '${value.round()} m';
