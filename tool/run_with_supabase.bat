@echo off
rem Runs the app against your own Supabase project.
if "%SUPABASE_URL%"=="" goto missing
if "%SUPABASE_ANON_KEY%"=="" goto missing
flutter run --dart-define=SUPABASE_URL=%SUPABASE_URL% --dart-define=SUPABASE_ANON_KEY=%SUPABASE_ANON_KEY% %*
exit /b
:missing
echo Set SUPABASE_URL and SUPABASE_ANON_KEY first.
exit /b 1
