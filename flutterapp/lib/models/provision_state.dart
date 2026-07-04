// lib/models/provision_state.dart
enum ProvisionState {
  idle,
  scanning,
  deviceFound,
  connecting,
  readyForCredentials,
  sending,
  waitingForResult,
  success,
  failed,
}

extension ProvisionStateX on ProvisionState {
  bool get isWorking =>
      this == ProvisionState.scanning ||
      this == ProvisionState.connecting ||
      this == ProvisionState.sending ||
      this == ProvisionState.waitingForResult;

  bool get canRetry =>
      this == ProvisionState.failed || this == ProvisionState.idle;

  bool get isSuccess => this == ProvisionState.success;
}
