-- One row per synced thing. The app owns the shape of `data`, so adding a field
-- in the app needs no migration here.
create sequence public.records_seq;

create table public.records (
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  kind text not null check (kind in ('recipe', 'plan', 'log', 'pantry', 'catalogue', 'extra', 'settings')),
  id text not null check (length(id) between 1 and 200),
  data jsonb,
  deleted boolean not null default false,
  -- Devices ask for everything newer than the last number they saw.
  seq bigint not null default 0,
  updated_at timestamptz not null default now(),
  primary key (user_id, kind, id),
  -- Room for a few downscaled photos, and a stop on runaway clients.
  check (data is null or pg_column_size(data) <= 6 * 1024 * 1024)
);

create index records_since on public.records (user_id, seq);

create function public.stamp_record() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  new.seq := nextval('public.records_seq');
  new.updated_at := now();
  if new.deleted then new.data := null; end if;
  return new;
end
$$;

create trigger stamp_record before insert or update on public.records
  for each row execute function public.stamp_record();

alter table public.records enable row level security;

create policy "People see and change only their own records" on public.records
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

revoke all on public.records from anon;
grant select, insert, update on public.records to authenticated;

-- How many nutrition estimates each person has asked for, to cap the cost.
create table public.estimate_usage (
  user_id uuid not null references auth.users (id) on delete cascade,
  day date not null,
  count integer not null default 0,
  primary key (user_id, day)
);

-- No policies: only the function below reaches this table.
alter table public.estimate_usage enable row level security;
revoke all on public.estimate_usage from anon, authenticated;

-- Counts one estimate for the caller and says whether it is within the limit.
create function public.claim_estimate() returns boolean
language plpgsql security definer set search_path = '' as $$
declare
  daily_limit constant integer := 30;
  used integer;
begin
  if auth.uid() is null then return false; end if;
  insert into public.estimate_usage as u (user_id, day, count)
  values (auth.uid(), (now() at time zone 'utc')::date, 1)
  on conflict (user_id, day) do update set count = u.count + 1
  returning count into used;
  return used <= daily_limit;
end
$$;

revoke all on function public.claim_estimate() from public, anon;
grant execute on function public.claim_estimate() to authenticated;
