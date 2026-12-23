import 'ascent_status.dart';

bool sameIntent(AscentStatus current, AscentStatus intended) => switch ((current, intended)) {
  (Proposed(), Proposed()) => true,
  (Confirmed(), Confirmed()) => true,
  (Published(), Published()) => true,
  (Rejected(), Rejected()) => true,
  (Archived(), Archived()) => true,
  _ => false,
};
