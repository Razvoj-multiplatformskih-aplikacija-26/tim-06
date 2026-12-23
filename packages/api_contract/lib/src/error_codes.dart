
abstract final class ErrorCodes {
  static const titleTooShort = 'title-too-short';
  static const descriptionTooLong = 'description-too-long';
  static const tooFewWaypoints = 'too-few-waypoints';
  static const invalidDistance = 'invalid-distance';
  static const startNotBelowSummit = 'start-not-below-summit';
  static const invalidTransition = 'invalid-transition';
  static const authorCannotConfirm = 'author-cannot-confirm';
  static const alreadyConfirmed = 'already-confirmed';
  static const reasonRequired = 'reason-required';
  static const ascentLocked = 'ascent-locked';
  static const notAllowed = 'not-allowed';
  static const notFound = 'not-found';

  static const idempotencyKeyReused = 'idempotency-key-reused';

  static const idempotencyKeyInUse = 'idempotency-key-in-use';

  static const badRequest = 'bad-request';
  static const unsupportedMediaType = 'unsupported-media-type';
  static const payloadTooLarge = 'payload-too-large';
  static const serverError = 'server-error';
  static const invalidCredentials = 'invalid-credentials';
  static const sessionExpired = 'session-expired';
  static const signInRequired = 'sign-in-required';
}
