/// Small service locator used to decouple construction from consumption.
///
/// Phase 1 uses the locator to hold the logger and save repository.
/// Gameplay features should depend on interfaces, never on concrete services.
library;

class ServiceLocator {
  ServiceLocator._internal();

  static final ServiceLocator instance = ServiceLocator._internal();

  final Map<Type, Object> _instances = <Type, Object>{};

  void registerSingleton<T>(T service) {
    _instances[T] = service as Object;
  }

  T singleton<T>() => _instances[T] as T;
}
