enum AppRole {
  passenger,
  driver,
  admin;

  static AppRole fromEnvironment() {
    const role = String.fromEnvironment('APP_ROLE', defaultValue: 'passenger');

    return switch (role.toLowerCase()) {
      'driver' => AppRole.driver,
      'admin' => AppRole.admin,
      _ => AppRole.passenger,
    };
  }
}
