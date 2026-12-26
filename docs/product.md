# Duely: Product Spec

> Know what you're paying, when you're paying, and where your money goes.

A Flutter app for iOS that tracks a person's recurring payments in one place: subscriptions, bills, rent, EMIs and insurance. The backend is Supabase.

**This is a learning project.** It will not be published to an app store. The aim is to learn Flutter and Supabase by building a small app that works end to end, so we prefer the simplest design that teaches something useful.

## 1. What the app answers

1. How much do I spend every month on recurring payments?
2. What is due next?
3. Which subscriptions are active?
4. Where does the money go?

## 2. Scope

| In | Out |
| --- | --- |
| Sign-up and login | UPI mandate tracking |
| Add, edit, pause and archive subscriptions | Bank or payment provider integrations |
| Payment calendar | Server push (FCM) and email |
| Mark payments paid or skipped | Receipts and attachments |
| Dashboard with category breakdown | Offline cache and sync |
| Reminders on the device | Custom categories, reports, AI, family accounts |
| | Android, store release |

## 3. Rules

1. A subscription and a payment are different things. One subscription has many payments.
2. The same payment is never recorded twice.
3. Editing a subscription changes future payments, never past or already recorded ones.
4. A paused, archived or ended subscription generates no new payments. Its history stays.
5. Archiving here does not cancel the real subscription. The app must say so.
6. "Paid" means the user marked it paid. It is not proof that money moved.
7. Money uses exact decimals, never floating point.
8. Each user sees only their own data.
9. The app never asks for card numbers, PINs or bank logins.

## 4. Features

### 4.1 Subscriptions

| Field | Example |
| --- | --- |
| Name | Netflix |
| Amount | 649 |
| Repeats every | 1 month |
| First payment date | 1 Jan 2027 |
| End date (optional) | None |
| Category | Entertainment |
| Payment method | UPI / Card / Cash / Bank |
| Remind me | 3 days before |
| Notes (optional) | Free text |

"Repeats every" is a number plus day, week, month or year. That covers every cycle: quarterly is 3 months, half-yearly is 6 months.

**Status:** active, paused, archived. An archived subscription leaves the main list and can be restored, which makes it active again.

Categories are a fixed list: Entertainment, Utilities, Software, Insurance, Housing, Loans, Health, Other.

### 4.2 Calendar

A month view with a list of the selected day's payments. Opening a payment lets the user mark it paid or skipped, or undo that.

| Shown as | Meaning |
| --- | --- |
| Upcoming | Due later |
| Due today | Due today |
| Overdue | Date passed, still not marked |
| Paid | Marked paid by the user |
| Skipped | User skipped this one |

### 4.3 Dashboard

- **Due this month:** the total of this month's payments, excluding skipped ones.
- **Monthly average:** active subscriptions spread evenly over the year, labelled as an estimate.
- **Next 7 days:** payments sorted by due date.
- **Active subscriptions:** the count.
- **By category:** a chart of the monthly average.

**Monthly average formula:** yearly cost ÷ 12, where yearly cost is the amount × (365 for days, 52 for weeks, 12 for months, 1 for years) ÷ the repeat number.

### 4.4 Reminders

Local notifications scheduled on the device, at 9:00 AM, the chosen number of days before a payment. Settings has one on/off switch. Reminders are rescheduled when the app opens or a payment or subscription changes.

## 5. Screens

**Bottom navigation:** Home, Subscriptions, Calendar.

**Others:** Login / Sign-up, Add / Edit Subscription, Subscription Details with payment history, Settings.

## 6. Technical design

| Part | Choice |
| --- | --- |
| App | Flutter, feature-first folders |
| State / navigation | Riverpod / GoRouter |
| Backend | Supabase Auth and PostgreSQL with row-level security |
| Reminders | `flutter_local_notifications` |

The app targets iOS only and runs on the iOS simulator, against Supabase running locally in Docker.

### 6.1 Tables

| Table | Columns |
| --- | --- |
| `profiles` | id (auth user ID), full_name, currency, timezone, created_at |
| `categories` | id, name, icon, color |
| `subscriptions` | id, user_id, category_id, name, amount, interval_count, interval_unit, first_payment_date, end_date, payment_method, status, reminder_days, notes, created_at, updated_at |
| `payments` | id, user_id, subscription_id, amount, due_date, status, paid_at |

- `amount` is `NUMERIC(12,2)`. Each user has one currency, so totals never mix currencies.
- `payments.status` stores only `pending`, `paid` or `skipped`. Upcoming, due today and overdue are worked out from the date.
- `payments` is unique on `subscription_id` and `due_date`.
- `categories` is read-only for users. Every other table has row-level security by user.

### 6.2 Generating payments

This is the core of the app. A PostgreSQL function creates any missing payments for the next 90 days. The app calls it after saving a subscription and when it opens.

- Running it twice gives the same result as running it once.
- It starts from the day the subscription was added, so an old first payment date does not fill the calendar with overdue items.
- Editing the amount or schedule replaces only pending payments due today or later.
- Dates count from the first payment date. Short months use their last day: 31 Jan → 28 Feb → 31 Mar.
- A yearly subscription may have no payment in the 90 days. Its next date is calculated from the schedule.

### 6.3 Folders

```text
apps/mobile/lib/core/       config, router, theme
apps/mobile/lib/features/   auth, subscriptions, calendar, dashboard, reminders, settings
apps/mobile/test/
supabase/                   migrations, tests, seed.sql, config.jsonc
docs/
```

## 7. Build order

| Step | Build | Done when | Teaches |
| --- | --- | --- | --- |
| 1 | Flutter project, local Supabase, tables, login | A user can sign in and cannot read another user's rows | Project setup, auth, row-level security |
| 2 | Add, edit, pause and archive subscriptions | Changes survive an app restart | Forms, validation, Riverpod |
| 3 | Payment generation, calendar, mark paid or skipped | Tests cover repeat runs, month-ends and unchanged history | SQL functions, date logic, testing |
| 4 | Dashboard | Totals match hand-calculated examples | Queries, charts |
| 5 | Reminders | A test reminder arrives on the device | Permissions, local notifications |

## 8. Ideas for later

Only if we want to learn that topic: Drift for offline use, FCM with Edge Functions and Cron for push, Storage for receipts, manual UPI mandate tracking.
