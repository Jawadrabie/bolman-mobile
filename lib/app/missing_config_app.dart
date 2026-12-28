import 'package:flutter/material.dart';

/// Shown when the app starts with neither backend keys nor demo mode.
class MissingConfigApp extends StatelessWidget {
  const MissingConfigApp({super.key});

  static const demoCommand = 'flutter run --dart-define=DEMO_MODE=true';

  @override
  Widget build(BuildContext context) => const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(Icons.key_off_outlined, size: 56),
                    SizedBox(height: 16),
                    Text(
                      'SUPABASE_URL and SUPABASE_ANON_KEY are not set.\nTo try the app without a backend, run:',
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'لم يتم ضبط مفاتيح Supabase.\nلتجربة التطبيق بدون خادم شغّل:',
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                    ),
                    SizedBox(height: 16),
                    SelectableText(demoCommand, textAlign: TextAlign.center),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
