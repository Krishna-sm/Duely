create or replace function public.create_profile_for_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name, currency, timezone)
  values (
    new.id,
    new.raw_user_meta_data ->> 'full_name',
    coalesce(new.raw_user_meta_data ->> 'currency', 'INR'),
    coalesce(new.raw_user_meta_data ->> 'timezone', 'Asia/Kolkata')
  );
  return new;
end;
$$;
