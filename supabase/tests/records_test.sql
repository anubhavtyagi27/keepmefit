\set ON_ERROR_STOP on
insert into auth.users values
  ('00000000-0000-0000-0000-00000000000a'), ('00000000-0000-0000-0000-00000000000b');

set role authenticated;
set test.uid = '00000000-0000-0000-0000-00000000000a';
insert into public.records (kind, id, data) values ('recipe', 'soup', '{"title":"Soup"}');
do $$
declare first bigint; second bigint;
begin
  select seq into first from public.records where id = 'soup';
  insert into public.records (kind, id, data, deleted) values ('recipe', 'soup', '{}', true)
    on conflict (user_id, kind, id) do update set data = excluded.data, deleted = excluded.deleted;
  select seq into second from public.records where id = 'soup';
  assert second > first, 'an update takes a newer sequence number';
  assert (select data is null from public.records where id = 'soup'), 'deleted rows keep no data';
end $$;

set test.uid = '00000000-0000-0000-0000-00000000000b';
do $$
begin
  assert (select count(*) from public.records) = 0, 'other people see nothing';
  begin
    insert into public.records (user_id, kind, id) values ('00000000-0000-0000-0000-00000000000a', 'recipe', 'x');
    raise exception 'wrote into another account';
  exception when insufficient_privilege then null;
  end;
  for i in 1..30 loop
    assert public.claim_estimate(), 'within the limit';
  end loop;
  assert not public.claim_estimate(), 'the 31st estimate is refused';
  begin
    perform * from public.estimate_usage;
    raise exception 'read the usage table';
  exception when insufficient_privilege then null;
  end;
end $$;

reset role;
delete from auth.users where id = '00000000-0000-0000-0000-00000000000a';
do $$ begin
  assert (select count(*) from public.records) = 0, 'deleting an account removes its records';
end $$;
\echo PASS
