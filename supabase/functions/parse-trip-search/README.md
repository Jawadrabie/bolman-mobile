# parse-trip-search

Optional helper for the free-text trip search. **It is not deployed**, and the app does not need it: the Dart parser in `lib/features/search/domain/trip_query_parser.dart` works alone and is asked first.

The function requires a signed-in user, accepts at most 200 characters, allows 10 calls per user per minute, stops after 6 seconds, and returns only known city ids, a date within 90 days and a part of the day. It cannot book or pay.

## Test

```bash
node --test supabase/functions/parse-trip-search/logic.test.ts
```

This covers `logic.ts`. `index.ts` has not been run against Supabase or Gemini.

## Deploy

1. Run `supabase/migrations/20261228120000_trip_search_rate_limit.sql`.
2. `supabase secrets set GEMINI_API_KEY=...`
3. `supabase functions deploy parse-trip-search`
4. Build the app with `--dart-define=AI_SEARCH=true`.
