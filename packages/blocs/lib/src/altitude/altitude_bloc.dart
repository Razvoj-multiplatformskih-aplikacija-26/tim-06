import 'package:bloc/bloc.dart';
import 'package:use_cases/use_cases.dart';

import 'altitude_event.dart';
import 'altitude_state.dart';

/// Tok jednog merenja visine: dodir, cekanje, ishod.
///
/// Bloc ne zna ni za plugin ni za senzor; zna samo za slucaj koriscenja, koji
/// iza sebe ima port. Zato se isti Bloc testira bez telefona.
class AltitudeBloc extends Bloc<AltitudeEvent, AltitudeState> {
  AltitudeBloc({required MeasureAltitude measureAltitude})
      : _measure = measureAltitude,
        super(const AltitudeIdle()) {
    on<AltitudeRequested>(_onRequested);
    on<AltitudeNoticeShown>((event, emit) => emit(const AltitudeIdle()));
  }

  final MeasureAltitude _measure;

  Future<void> _onRequested(AltitudeRequested event, Emitter<AltitudeState> emit) async {
    // Drugi dodir dok merenje traje ne salje nista: senzor vec cekamo.
    if (state is AltitudeMeasuring) return;
    emit(const AltitudeMeasuring());
    try {
      emit(AltitudeFinished(await _measure(event.peak)));
    } on Object catch (cause) {
      emit(AltitudeFailed(cause));
    }
  }
}
