const reconnectBaseDelay = Duration(seconds: 1);
const reconnectMaxDelay = Duration(seconds: 30);

Duration reconnectDelayFor(int failureCount) {
  final doublings = failureCount.clamp(0, 5);
  final delay = reconnectBaseDelay * (1 << doublings);
  return delay > reconnectMaxDelay ? reconnectMaxDelay : delay;
}
