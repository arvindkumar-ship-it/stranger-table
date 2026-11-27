# Progress

> v0.8: Supabase removed. The app now uses local auth and a local JSON database (see README). Phase notes below are historical.
- [x] Phase 1: package manifest, TypeScript, Tailwind, ESLint, environment template, root layout, initial landing page, Supabase server client and session middleware.
- [ ] Phase 1 validation: install, lint, typecheck, build.
- [ ] Phase 2: foundation migration authored; remaining schema, matching functions, storage policies, seed data and database tests pending.
- [ ] Phase 3: authentication and onboarding.
- [ ] Phase 4: complete landing and shared shadcn components.
- [ ] Phase 5: student dashboard and matching.
- [ ] Phase 6: lifecycle and connections.
- [ ] Phase 7: cards, notifications, passport.
- [ ] Phase 8: admin and moderation.
- [ ] Phase 9: automated integration tests, fixes and production deployment.

Next file: supabase/migrations/002_matching_schema.sql

## Phase 2 snapshot
- [x] 002 matching schema and transactional RPC source
- [x] 003 lifecycle, RLS, storage, admin RPC source
- [x] 004 seed: 16 interests, 6 preferences, 7 categories, 63 questions, 6 achievements
- [x] 005 group integrity and scheduled-job RPC
- [x] Node source-contract tests
- [x] SQL authorization and matching integration test scripts authored
- [ ] Execute migrations and SQL integration tests on disposable Supabase instance
- [ ] Concurrent multi-session tests and remaining lifecycle tests
- [ ] Separate connection consent, targeted repeat matches, explicit contact sharing, account deletion
- [ ] Phase 3 auth/onboarding routes and server validation

## Phase 3
- [x] Server Supabase session client, auth callback and route guards
- [x] Registration, login, logout, email confirmation and password recovery source
- [x] Persistent four-step onboarding, Zod validation, private avatar upload
- [x] Domain classification and minimal admin verification UI
- [x] Initial policy pages, loading and error boundaries
- [ ] Live Supabase authentication, storage and RLS tests
- [ ] Full dashboards, matching UI and remaining phases

## Phase 4
- [x] Personal email registration and automatic internal campus assignment
- [x] Incremental migration 007, aggregate public stats RPC
- [x] Landing page, public navigation, footer, FAQ, About, How It Works, Tables
- [x] Reusable button/card, dismissible auth notifications, motion and font integration
- [x] Source contract tests
- [ ] Global toast queue, full shadcn registry, verified live migration, build, browser/mobile tests
- [ ] Phases 5–9

## Phase 5
- [x] Student shell, desktop sidebar, mobile navigation
- [x] Database-backed dashboard, category cards and daily icebreaker
- [x] Matching request form, waiting queue, cancel request, periodic refresh
- [x] Anonymous invitation list, accept/decline, detail page and mutual reveal
- [x] Signed private photo, report, block and cancel actions
- [x] Notification inbox and mark read; profile and settings
- [x] Admin location editor with incremental migration and audit trigger reuse
- [x] Source-contract tests (20 passing)
- [ ] Live SQL and browser verification, concurrent requests, typecheck, lint and production build
- [x] Phase 6 feedback and mutual connections UI
- [ ] Phase 7 cards and passport UI; group sessions and full admin features

## Phase 6

- [x] Private attendance, feedback, agreed outcomes and admin activity record for discrepancies
- [x] Separate post-completion connection choices, private to each voter
- [x] Connections page, mutual contact sharing and withdrawal, targeted repeat invitation
- [x] Incremental migration 010 and rollback-only database integration scenarios
- [ ] Live Supabase and signed-in browser acceptance on the deployment
- [ ] Phase 7 conversation cards, notifications and passport

## Phase 7

- [x] 63 seeded prompts, category filter, shuffle and personal favourites
- [x] Personal passport totals, six achievement stamps, progress and PNG export
- [x] Inbox pagination, unread count, notification links and read controls
- [x] Database reminder schedule script and setup instructions
- [x] Incremental migration 011 and SQL regression fixture
- [ ] Live deployment, scheduler activation and signed-in browser acceptance
- [ ] Phase 8 admin dashboard and moderation
