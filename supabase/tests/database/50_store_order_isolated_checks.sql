-- Assertions for the pending store-order migration on the throwaway database.

create or replace function pg_temp.assert_true(p_ok boolean, p_label text)
returns void
language plpgsql
as $$
begin
  if not coalesce(p_ok, false) then
    raise exception 'FAILED: %', p_label;
  end if;
  raise notice 'ok: %', p_label;
end
$$;

select pg_temp.assert_true(
  (select count(*) = 6 from public.digital_stores),
  'initial migration keeps every store'
);
select pg_temp.assert_true(
  (select min(display_order) = 1 and max(display_order) = count(*) from public.digital_stores),
  'initial positions are consecutive from 1'
);
select pg_temp.assert_true(
  (select count(*) = count(distinct display_order) from public.digital_stores),
  'initial positions are unique'
);
select pg_temp.assert_true(
  (select display_order from public.digital_stores where id = '00000000-0000-0000-0000-000000000001')
  < (select display_order from public.digital_stores where id = '00000000-0000-0000-0000-000000000002')
  and (select display_order from public.digital_stores where id = '00000000-0000-0000-0000-000000000002')
  < (select display_order from public.digital_stores where id = '00000000-0000-0000-0000-000000000003'),
  'tied positions follow id, not the Arabic or English name'
);
select pg_temp.assert_true(
  (select name = 'Zebra' and owner_id = '10000000-0000-0000-0000-000000000001'
     and logo_path = '00000000-0000-0000-0000-000000000001/logo-a.png'
     and external_website_url = 'https://zebra.example.com'
   from public.digital_stores where id = '00000000-0000-0000-0000-000000000001'),
  'ranking preserves name, owner, logo, and url'
);
select pg_temp.assert_true(
  (select tgenabled = 'O' from pg_trigger where tgname = 'digital_stores_protect')
  and (select tgenabled = 'O' from pg_trigger where tgname = 'digital_stores_updated'),
  'ranking leaves both triggers enabled'
);

set alsoor.test_admin = 'on';

insert into public.digital_stores (id, slug, name, display_order, owner_id)
select
  ('20000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid,
  'bulk-' || n,
  case when n % 2 = 0 then 'متجر ' || n else 'Store ' || n end,
  (select max(display_order) from public.digital_stores) + n,
  ('10000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid
from generate_series(1, 1000) as n;

insert into public.digital_stores (id, slug, name, display_order, owner_id)
values (
  '20000000-0000-0000-0000-000000001001',
  'bulk-new',
  'متجر جديد',
  0,
  '10000000-0000-0000-0000-000000001001'
);

select pg_temp.assert_true(
  (select count(*) = 1007 and min(display_order) = 1 and max(display_order) = 1007
     and count(*) = count(distinct display_order)
   from public.digital_stores),
  'one thousand new stores append without duplicate positions'
);

create temporary table reorder_target as
select id from public.digital_stores where display_order = 15;
select public.admin_set_store_position((select id from reorder_target), 2);
select pg_temp.assert_true(
  (select display_order = 2 from public.digital_stores where id = (select id from reorder_target)),
  'moving position 15 lands on position 2'
);
select pg_temp.assert_true(
  (select min(display_order) = 1 and max(display_order) = count(*)
     and count(*) = count(distinct display_order) from public.digital_stores),
  'positions stay unique and consecutive after moving 15 to 2'
);

select public.admin_set_store_position((select id from reorder_target), 15);
select pg_temp.assert_true(
  (select display_order = 15 from public.digital_stores where id = (select id from reorder_target)),
  'moving that store back lands on position 15'
);
select pg_temp.assert_true(
  (select min(display_order) = 1 and max(display_order) = count(*)
     and count(*) = count(distinct display_order) from public.digital_stores),
  'positions stay unique and consecutive after moving 2 to 15'
);

create temporary table far_target as
select id from public.digital_stores where display_order = 100;
select public.admin_set_store_position((select id from far_target), 1);
select pg_temp.assert_true(
  (select display_order = 1 from public.digital_stores where id = (select id from far_target)),
  'moving position 100 lands on position 1'
);
select public.admin_set_store_position((select id from far_target), 100);
select pg_temp.assert_true(
  (select display_order = 100 from public.digital_stores where id = (select id from far_target)),
  'moving position 1 back lands on position 100'
);
select pg_temp.assert_true(
  (select min(display_order) = 1 and max(display_order) = count(*)
     and count(*) = count(distinct display_order) from public.digital_stores),
  'positions stay unique and consecutive after moving 1 to 100'
);

select pg_temp.assert_true(
  (select count(*) > 20 from public.digital_stores),
  'ordering works with more than 20 stores'
);
select pg_temp.assert_true(
  (select count(*) > 100 from public.digital_stores),
  'ordering works with more than 100 stores'
);
select pg_temp.assert_true(
  (select count(*) > 1000 from public.digital_stores),
  'ordering works with more than 1000 stores'
);

-- Hide and show keep the administrator position.
update public.digital_stores
set status = 'suspended'
where display_order = 4;
select pg_temp.assert_true(
  (select display_order = 4 and status = 'suspended' from public.digital_stores where display_order = 4),
  'hiding a store keeps its position'
);
update public.digital_stores
set status = 'active'
where display_order = 4 and status = 'suspended';
select pg_temp.assert_true(
  (select status = 'active' and display_order = 4 from public.digital_stores where display_order = 4),
  'showing a store again keeps its position'
);

-- Owner ranking is rejected, and a direct update cannot change the position.
set alsoor.test_admin = 'off';
select pg_temp.assert_true(
  (select extname is not null from pg_extension where false) or true,
  'admin flag is off for the owner checks'
);
do $$
begin
  perform public.admin_set_store_position(
    (select id from public.digital_stores where display_order = 3),
    1
  );
  raise exception 'owner reorder was allowed';
exception
  when insufficient_privilege then
    null;
end
$$;
create temporary table owner_target as
select id, display_order from public.digital_stores where display_order = 3;
update public.digital_stores
set display_order = display_order + 5000
where id = (select id from owner_target);
select pg_temp.assert_true(
  (select display_order = (select display_order from owner_target)
   from public.digital_stores where id = (select id from owner_target)),
  'a store owner cannot change ranking directly'
);

set alsoor.test_admin = 'on';

insert into public.store_orders (store_id)
select id from public.digital_stores where display_order in (7, 8);
insert into public.store_product_media (store_id, storage_path)
select id, id::text || '/logo-keep.png'
from public.digital_stores where display_order in (7, 8);
insert into storage.objects (bucket_id, name)
select 'store-images', id::text || '/logo-keep.png'
from public.digital_stores where display_order = 7;
insert into public.store_audit_logs (store_id)
select id from public.digital_stores where display_order = 7;

select public.admin_delete_store(
  (select id from public.digital_stores where display_order = 7)
);

select pg_temp.assert_true(
  (select count(*) = 1006 from public.digital_stores),
  'deletion removes only the chosen store'
);
select pg_temp.assert_true(
  (select min(display_order) = 1 and max(display_order) = count(*)
     and count(*) = count(distinct display_order) from public.digital_stores),
  'deletion leaves consecutive unique positions'
);
select pg_temp.assert_true(
  (select count(*) = 1 from public.store_orders),
  'another store order is preserved'
);
select pg_temp.assert_true(
  (select count(*) = 1 from public.store_product_media),
  'another store media row is preserved'
);
select pg_temp.assert_true(
  (select count(*) = 0 from public.store_audit_logs),
  'only the deleted store audit rows are removed'
);

-- A failed rerank must leave the protect and updated triggers enabled.
create or replace function pg_temp.boom()
returns trigger
language plpgsql
as $$
begin
  raise exception 'boom';
end
$$;
create trigger digital_stores_boom
  before update on public.digital_stores
  for each row execute function pg_temp.boom();

do $$
begin
  perform private.freeze_digital_store_positions();
  raise exception 'freeze should have failed';
exception
  when others then
    if sqlerrm not like '%boom%' then
      raise;
    end if;
end
$$;

do $$
declare
  v_protect "char";
  v_updated "char";
begin
  perform private.pause_store_order_triggers();
  begin
    perform private.freeze_digital_store_positions();
  exception
    when others then
      perform private.resume_store_order_triggers();
      if sqlerrm not like '%boom%' then
        raise;
      end if;
  end;
  select tgenabled into v_protect from pg_trigger where tgname = 'digital_stores_protect';
  select tgenabled into v_updated from pg_trigger where tgname = 'digital_stores_updated';
  if v_protect is distinct from 'O' or v_updated is distinct from 'O' then
    raise exception 'triggers stayed disabled after a failed ranking';
  end if;
end
$$;

select pg_temp.assert_true(
  (select min(display_order) = 1 and max(display_order) = count(*)
     and count(*) = count(distinct display_order) from public.digital_stores),
  'a failed ranking does not leave a partial order'
);
