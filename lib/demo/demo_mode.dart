/// True when the app is built with `--dart-define=DEMO_MODE=true`: it then runs
/// on an in-app backend with fictional data instead of Supabase.
const isDemoMode = bool.fromEnvironment('DEMO_MODE');

const demoPassword = 'demo1234';
const demoPassengerEmail = 'passenger@demo.bolman.app';
const demoDriverEmail = 'driver@demo.bolman.app';
