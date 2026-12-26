begin;
create extension if not exists pgtap with schema extensions;
select no_plan();

insert into auth.users (id, email, raw_user_meta_data) values
  ('00000000-0000-0000-0000-00000000000a', 'a@example.com', '{"full_name": "User A"}'),
  ('00000000-0000-0000-0000-00000000000b', 'b@example.com', '{"full_name": "User B"}');
insert into public.subscriptions
  (id, user_id, category_id, name, amount, interval_count, interval_unit, first_payment_date, payment_method, reminder_days)
values
  ('10000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000a', 1, 'A plan', 100, 1, 'month', '2027-01-01', 'upi', 3);
insert into public.payments (id, user_id, subscription_id, amount, due_date) values
  ('20000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000a', '10000000-0000-0000-0000-00000000000a', 100, '2027-01-01');

select results_eq(
  $$select relname::text from pg_class where relnamespace = 'public'::regnamespace and relkind = 'r' and not relrowsecurity$$,
  array[]::text[],
  'every public table has row-level security on'
);

set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-0000-0000-00000000000b", "role": "authenticated"}';

select lives_ok(
  $$insert into public.subscriptions
      (id, user_id, category_id, name, amount, interval_count, interval_unit, first_payment_date, payment_method, reminder_days)
    values
      ('10000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-00000000000b', 1, 'B plan', 200, 1, 'month', '2027-01-01', 'card', 3)$$,
  'B adds their own subscription'
);
select lives_ok(
  $$insert into public.payments (id, user_id, subscription_id, amount, due_date) values
      ('20000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-00000000000b', '10000000-0000-0000-0000-00000000000b', 200, '2027-01-01')$$,
  'B adds their own payment'
);

select results_eq('select full_name from public.profiles', array['User B'], 'B reads only their own profile');
select results_eq('select name from public.subscriptions', array['B plan'], 'B reads only their own subscription');
select results_eq('select amount from public.payments', array[200.00], 'B reads only their own payment');
select is((select count(*) from public.categories), 8::bigint, 'B reads the categories');

update public.profiles set full_name = 'Changed';
update public.subscriptions set name = 'Changed';
update public.payments set amount = 1;
select results_eq('select full_name from public.profiles', array['Changed'], 'B changes their own profile');
select results_eq('select name from public.subscriptions', array['Changed'], 'B changes their own subscription');
select results_eq('select amount from public.payments', array[1.00], 'B changes their own payment');

select throws_ok(
  $$insert into public.subscriptions
      (user_id, category_id, name, amount, interval_count, interval_unit, first_payment_date, payment_method, reminder_days)
    values
      ('00000000-0000-0000-0000-00000000000a', 1, 'Planted', 1, 1, 'month', '2027-01-01', 'upi', 3)$$,
  '42501', 'new row violates row-level security policy for table "subscriptions"',
  'B cannot add a subscription for A'
);
select throws_ok(
  $$insert into public.payments (user_id, subscription_id, amount, due_date) values
      ('00000000-0000-0000-0000-00000000000a', '10000000-0000-0000-0000-00000000000a', 1, '2027-02-01')$$,
  '42501', 'new row violates row-level security policy for table "payments"',
  'B cannot add a payment for A'
);
select throws_ok(
  $$update public.subscriptions set user_id = '00000000-0000-0000-0000-00000000000a'$$,
  '42501', 'new row violates row-level security policy for table "subscriptions"',
  'B cannot hand their subscription to A'
);
select throws_ok(
  $$update public.payments set user_id = '00000000-0000-0000-0000-00000000000a'$$,
  '42501', 'new row violates row-level security policy for table "payments"',
  'B cannot hand their payment to A'
);

select throws_ok(
  $$insert into public.payments (user_id, subscription_id, amount, due_date) values
      ('00000000-0000-0000-0000-00000000000b', '10000000-0000-0000-0000-00000000000a', 1, '2027-02-01')$$,
  '23503', null,
  'B cannot add a payment to A''s subscription'
);
select throws_ok(
  $$update public.payments set subscription_id = '10000000-0000-0000-0000-00000000000a', due_date = '2027-02-01'$$,
  '23503', null,
  'B cannot move their payment to A''s subscription'
);

select throws_ok(
  $$insert into public.profiles (id) values ('00000000-0000-0000-0000-00000000000b')$$,
  '42501', 'permission denied for table profiles', 'B cannot add a profile'
);
select throws_ok('delete from public.profiles', '42501', 'permission denied for table profiles', 'B cannot delete a profile');
select throws_ok(
  $$insert into public.categories (id, name, icon, color) values (9, 'Pets', 'pets', '#000000')$$,
  '42501', 'permission denied for table categories', 'B cannot add a category'
);
select throws_ok($$update public.categories set name = 'x'$$, '42501', 'permission denied for table categories', 'B cannot change a category');
select throws_ok('delete from public.categories', '42501', 'permission denied for table categories', 'B cannot delete a category');

delete from public.payments;
delete from public.subscriptions;

reset role;
select results_eq('select user_id::text from public.payments', array['00000000-0000-0000-0000-00000000000a'], 'deleting every payment as B removes only B''s');
select results_eq('select user_id::text from public.subscriptions', array['00000000-0000-0000-0000-00000000000a'], 'deleting every subscription as B removes only B''s');
select results_eq(
  $$select p.full_name, s.name, y.amount
    from public.profiles p
    join public.subscriptions s on s.user_id = p.id
    join public.payments y on y.subscription_id = s.id$$,
  $$values ('User A', 'A plan', 100.00)$$,
  'A''s rows are unchanged by B''s updates'
);

set local role anon;
set local request.jwt.claims = '{"role": "anon"}';
select throws_ok(
  format('select * from public.%I', name),
  '42501', format('permission denied for table %s', name),
  format('a signed-out visitor cannot read %s', name)
) from unnest(array['profiles', 'categories', 'subscriptions', 'payments']) as name;

reset role;
select * from finish();
rollback;
