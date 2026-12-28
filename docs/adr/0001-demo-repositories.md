# 1. Demo mode behind repository interfaces

**Status:** accepted

## Context

The app needs a Supabase project, and the booking rules live in Postgres functions. Someone who clones the repository has neither, so they could not run it.

## Decision

Cubits depend on repository interfaces. `lib/app/di/app_dependencies.dart` chooses between the Supabase implementations and a demo backend that lives in memory (`lib/data/demo/`). The demo backend follows the same rules as the SQL functions: seat holds that expire, overlapping route segments, wallet charges and refunds, the one-hour change cutoff, and the order of checks when a ticket is scanned. It raises the same error texts, so both go through the same error mapping.

## Alternatives

- **A shared test Supabase project.** Needs keys in the repository, can be broken by any visitor, and needs a network.
- **Static JSON.** Shows screens, but cannot show a seat being taken by someone else.

## Consequences

- The same backend drives the tests, with a clock the test controls.
- The rules exist twice, in SQL and in Dart. They can drift apart, and only the SQL counts. Tests against the demo backend say nothing about the SQL.
