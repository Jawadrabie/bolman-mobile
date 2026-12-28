# Runs the app against your own Supabase project.
# Set SUPABASE_URL and SUPABASE_ANON_KEY in the environment first.
if (-not $env:SUPABASE_URL -or -not $env:SUPABASE_ANON_KEY) {
  Write-Error 'Set SUPABASE_URL and SUPABASE_ANON_KEY first.'
  exit 1
}
flutter run "--dart-define=SUPABASE_URL=$env:SUPABASE_URL" "--dart-define=SUPABASE_ANON_KEY=$env:SUPABASE_ANON_KEY" @args
