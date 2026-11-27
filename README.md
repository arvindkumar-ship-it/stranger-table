# Stranger Table — local edition (v0.8)

Stranger Table now runs **entirely on your own machine**. Supabase has been removed:
no cloud project, no SQL migrations, no email verification, no API keys.

- **Local accounts** — email + password, hashed with scrypt, httpOnly session cookie (30 days).
- **Local database** — a single JSON file at `data/db.json`, created and seeded automatically on first run
  (interests, 7 table categories, 63 conversation cards, 6 passport stamps and one default meeting location).
  Writes are synchronous transactions, so the matching queue is race-free. Sized for a pilot of ~10–50 students.
- **Stranger chat** — once both students accept a table, names are revealed and a private chat opens
  (Messages in the sidebar, or the *Chat* button on the table). New messages appear within ~2.5 seconds.
  Blocking a student or suspending an account closes the chat immediately.

## Run it

Requires Node.js 20+ (22 recommended).

```bash
npm install
cp .env.example .env.local      # Windows: copy .env.example .env.local
npm run dev                      # http://localhost:3000
```

To let other phones/laptops on the same Wi-Fi join (e.g. 10 friends testing together):

```bash
npm run dev:lan                  # then open http://<your-computer-IP>:3000 on each device
```

For a faster, production-style run: `npm run build` then `npm run start:lan`.
(The build downloads the Inter / Playfair fonts from Google once; without internet the dev server falls back to system fonts.)

## Admin

Admins are normal accounts with the admin role. Either:

- put the email in `ADMIN_EMAILS` in `.env.local` (comma-separated) before registering / signing in, or
- after registering, run `npm run make-admin -- you@example.com`, then sign out and in again.

The admin panel (`/admin`) lets you suspend/restore students, **set a temporary password** for a student who
forgot theirs (there is no email service), manage meeting locations and read the activity log.

## Try the full flow with two students

1. Open two browser profiles (or one normal + one incognito window). Register student A and student B and finish the 4 onboarding steps.
2. A: *Find a Stranger* → pick a table, date, time, duration and mode → *Find my stranger*. A is now in the queue.
3. B: *Find a Stranger* → A's slot is listed under **Strangers waiting right now** → *Join this table*.
4. Both open *My Tables* and press *Accept table*. Names are revealed.
5. Press *Chat with …* (or open *Messages*) and talk. Messages show up on the other side automatically.

## Data and reset

Everything lives in `data/` (database + uploaded profile photos). It is git-ignored.
Stop the server and delete the `data` folder to start fresh. Set `DATA_DIR` to store it elsewhere.

## Checks

`npm test`, `npm run typecheck`, `npm run lint`, `npm run build`.

## Where things live

| Path | What it does |
| --- | --- |
| `lib/store/db.ts` | JSON database, schema types, seeding, `read()` / `tx()` |
| `lib/store/core.ts` | All business rules (matching, invitations, feedback, connections, passport, admin, chat) — ported from the old SQL functions |
| `lib/store/passwords.ts` | scrypt password hashing and session tokens |
| `lib/store/files.ts` | Private profile-photo storage |
| `lib/auth.ts` | Session cookie, `requireStudent` / `requireAdmin` guards, background jobs (expiry + reminders) |
| `app/api/chat/[peerId]` | Chat API (poll + send) |
| `app/dashboard/chats` | Messages list and chat room pages |
| `components/chat-room.tsx` | Live chat UI |
