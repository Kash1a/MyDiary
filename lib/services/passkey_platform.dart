abstract class PasskeyPlatform {
  bool get supported;
  Future<String?> register();
  Future<bool> authenticate(String record);
}
