/// What the app should do for the current iOS notification authorization.
///
/// The system dialog is requested only while the person has not chosen.
/// Denied and restricted stay quiet so the dialog is not shown again.
enum NotificationPermissionStep {
  requestSystemDialog,
  registerToken,
  leaveDenied,
}

NotificationPermissionStep notificationPermissionStep(String status) {
  switch (status) {
    case 'notDetermined':
      return NotificationPermissionStep.requestSystemDialog;
    case 'authorized':
    case 'provisional':
      return NotificationPermissionStep.registerToken;
    case 'denied':
    case 'restricted':
      return NotificationPermissionStep.leaveDenied;
    default:
      return NotificationPermissionStep.leaveDenied;
  }
}

/// Whether the first-launch country flow should run.
///
/// A saved country is kept. After one attempt, including a denial, the system
/// location dialog is not shown again.
bool shouldAskBrowseCountry({String? countryId, required bool alreadyAsked}) {
  if (countryId != null && countryId.isNotEmpty) return false;
  if (alreadyAsked) return false;
  return true;
}
