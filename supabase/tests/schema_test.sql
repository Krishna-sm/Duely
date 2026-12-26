begin;
create extension if not exists pgtap with schema extensions;
select no_plan();

select results_eq(
  'select name from public.categories order by id',
  array['Entertainment', 'Utilities', 'Software', 'Insurance', 'Housing', 'Loans', 'Health', 'Other'],
  'the migration adds the eight categories'
);
select col_type_is('public', 'subscriptions', 'amount', 'numeric(12,2)', 'subscription amount is an exact decimal');
select col_type_is('public', 'payments', 'amount', 'numeric(12,2)', 'payment amount is an exact decimal');

insert into auth.users (id, email, raw_user_meta_data) values
  ('00000000-0000-0000-0000-00000000000a', 'a@example.com', '{"full_name": "User A"}'),
  ('00000000-0000-0000-0000-00000000000b', 'b@example.com', null);

select results_eq(
  'select full_name, currency, timezone from public.profiles order by id',
  $$values ('User A', 'INR', 'Asia/Kolkata'), (null, 'INR', 'Asia/Kolkata')$$,
  'signing up creates a profile, with or without a name'
);

insert into auth.users (id, email, raw_user_meta_data) values
  ('00000000-0000-0000-0000-00000000000c', 'c@example.com', '{"currency": "USD", "timezone": "America/New_York"}');
select results_eq(
  $$select currency, timezone from public.profiles where id = '00000000-0000-0000-0000-00000000000c'$$,
  $$values ('USD', 'America/New_York')$$,
  'signing up saves the chosen currency and timezone'
);

insert into public.subscriptions
  (id, user_id, category_id, name, amount, interval_count, interval_unit, first_payment_date, payment_method, reminder_days, updated_at)
values
  ('10000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000a', 1, 'Netflix', 649.00, 1, 'month', '2027-01-01', 'upi', 3, '2020-01-01');
insert into public.payments (id, user_id, subscription_id, amount, due_date) values
  ('20000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000a', '10000000-0000-0000-0000-00000000000a', 649.00, '2027-01-01');

select lives_ok(
  format('update public.subscriptions set %I = %L', field, value),
  format('subscription %s accepts %s', field, value)
) from (values
  ('interval_unit', 'day'), ('interval_unit', 'week'), ('interval_unit', 'month'), ('interval_unit', 'year'),
  ('payment_method', 'upi'), ('payment_method', 'card'), ('payment_method', 'cash'), ('payment_method', 'bank'),
  ('status', 'active'), ('status', 'paused'), ('status', 'archived'),
  ('reminder_days', '0'), ('end_date', '2027-01-01')
) as allowed (field, value);

select throws_ok(
  format('update public.subscriptions set %I = %L', field, value),
  '23514', null,
  format('subscription %s rejects "%s"', field, value)
) from (values
  ('interval_unit', 'quarter'), ('payment_method', 'cheque'), ('status', 'ended'),
  ('amount', '0'), ('interval_count', '0'), ('reminder_days', '-1'),
  ('end_date', '2026-12-31'), ('name', ' ')
) as forbidden (field, value);

select cmp_ok(
  (select updated_at from public.subscriptions), '>', '2020-01-01'::timestamptz,
  'editing a subscription moves updated_at'
);

select lives_ok($$update public.payments set status = 'paid', paid_at = now()$$, 'a payment can be paid');
select lives_ok($$update public.payments set status = 'skipped', paid_at = null$$, 'a payment can be skipped');
select lives_ok($$update public.payments set status = 'pending'$$, 'a payment can go back to pending');
select throws_ok($$update public.payments set status = 'overdue'$$, '23514', null, 'payment status rejects "overdue"');
select throws_ok($$update public.payments set status = 'paid'$$, '23514', null, 'a paid payment needs paid_at');
select throws_ok($$update public.payments set paid_at = now()$$, '23514', null, 'a pending payment cannot have paid_at');
select throws_ok(
  $$insert into public.payments (user_id, subscription_id, amount, due_date)
    select user_id, subscription_id, amount, due_date from public.payments$$,
  '23505', null,
  'the same payment cannot be recorded twice'
);

delete from auth.users where id = '00000000-0000-0000-0000-00000000000a';
select is_empty(
  $$select id from public.profiles where id = '00000000-0000-0000-0000-00000000000a'
    union all select id from public.subscriptions
    union all select id from public.payments$$,
  'deleting a user deletes their data'
);

select * from finish();
rollback;
