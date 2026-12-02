-- Concurrent reaction inserts, changes, and removals.
-- This file commits. It runs last and deletes the rows it creates.
-- Other test files roll back, so they never see this data.

create extension if not exists dblink;

create or replace procedure tests.run_reaction_concurrency()
language plpgsql
as $$
declare
  v_owner uuid;
  v_listing uuid;
  v_dup uuid;
  v_ids uuid[] := array[]::uuid[];
  v_conn text;
  v_i integer;
  v_name text;
  v_error text;
  v_accepted integer := 0;
  v_rejected integer := 0;
  v_up bigint;
  v_down bigint;
  v_reaction text;
begin
  v_owner := tests.create_user('race-owner@example.com', 'Owner');
  v_listing := tests.create_live_listing(v_owner, 'Race lamp');
  update public.listing_stats
    set view_count = 9, contact_count = 4, favorite_count = 2, share_count = 1
    where listing_id = v_listing;
  for v_i in 1..8 loop
    v_ids := v_ids || tests.create_user(format('race-user-%s@example.com', v_i), 'Racer');
  end loop;
  v_dup := tests.create_user('race-dup@example.com', 'Dup');
  commit;

  v_conn := format(
    'host=%s port=%s dbname=%s user=postgres',
    split_part(current_setting('unix_socket_directories'), ',', 1),
    current_setting('port'),
    current_database()
  );

  for v_i in 1..8 loop
    v_name := 'race' || v_i;
    perform dblink_connect(v_name, v_conn);
    perform *
      from dblink(
        v_name,
        format('select set_config(%L, %L, false)', 'request.jwt.claim.sub', v_ids[v_i]::text)
      ) as t(value text);
    perform *
      from dblink(
        v_name,
        format(
          'select set_config(%L, %L, false)',
          'request.jwt.claims',
          json_build_object('sub', v_ids[v_i], 'role', 'authenticated')::text
        )
      ) as t(value text);
    perform dblink_exec(v_name, 'set role authenticated');
  end loop;

  for v_i in 1..8 loop
    perform dblink_send_query(
      'race' || v_i,
      format(
        'insert into public.listing_reactions (listing_id, reaction) values (%L::uuid, %L)',
        v_listing, 'up'
      )
    );
  end loop;

  for v_i in 1..8 loop
    v_name := 'race' || v_i;
    begin
      perform * from dblink_get_result(v_name) as r(status text);
      v_error := dblink_error_message(v_name);
    exception when others then
      v_error := sqlerrm;
    end;
    if v_error = 'OK' then
      v_accepted := v_accepted + 1;
    else
      perform tests.record(false, 'concurrent reaction insert', v_error);
    end if;
    perform dblink_disconnect(v_name);
  end loop;

  perform tests.eq(v_accepted, 8, 'eight concurrent reactions are accepted');
  select reaction_up_count, reaction_down_count
    into v_up, v_down
    from public.listing_stats
    where listing_id = v_listing;
  perform tests.eq(v_up, 8::bigint, 'concurrent inserts increment the up count once each');
  perform tests.eq(v_down, 0::bigint, 'concurrent up reactions leave the down count at zero');
  perform tests.eq(
    (select view_count::text || ',' || contact_count::text || ',' || favorite_count::text || ',' || share_count::text
       from public.listing_stats where listing_id = v_listing),
    '9,4,2,1',
    'concurrent reactions do not change the other listing counters'
  );
  perform tests.eq(
    (select count(*)::integer from public.listing_reactions where listing_id = v_listing),
    8,
    'concurrent inserts create one row per user'
  );

  perform dblink_connect('dup1', v_conn);
  perform dblink_connect('dup2', v_conn);
  foreach v_name in array array['dup1', 'dup2'] loop
    perform *
      from dblink(
        v_name,
        format('select set_config(%L, %L, false)', 'request.jwt.claim.sub', v_dup::text)
      ) as t(value text);
    perform *
      from dblink(
        v_name,
        format(
          'select set_config(%L, %L, false)',
          'request.jwt.claims',
          json_build_object('sub', v_dup, 'role', 'authenticated')::text
        )
      ) as t(value text);
    perform dblink_exec(v_name, 'set role authenticated');
  end loop;
  perform dblink_send_query('dup1', format(
    'insert into public.listing_reactions (listing_id, reaction) values (%L::uuid, %L)',
    v_listing, 'up'));
  perform dblink_send_query('dup2', format(
    'insert into public.listing_reactions (listing_id, reaction) values (%L::uuid, %L)',
    v_listing, 'up'));
  foreach v_name in array array['dup1', 'dup2'] loop
    begin
      perform * from dblink_get_result(v_name) as r(status text);
      v_error := dblink_error_message(v_name);
    exception when others then
      v_error := sqlerrm;
    end;
    if v_error = 'OK' then
      v_accepted := v_accepted + 1;
    elsif v_error ilike '%duplicate key%' or v_error ilike '%23505%' then
      v_rejected := v_rejected + 1;
    else
      perform tests.record(false, 'duplicate concurrent reaction', v_error);
    end if;
    perform dblink_disconnect(v_name);
  end loop;

  perform tests.eq(v_rejected, 1, 'one of two concurrent inserts for the same user is rejected');
  perform tests.eq(
    (select count(*)::integer from public.listing_reactions
      where listing_id = v_listing and user_id = v_dup),
    1,
    'the same user still has one reaction after a concurrent insert'
  );
  select reaction into v_reaction
    from public.listing_reactions
    where listing_id = v_listing and user_id = v_dup;
  select reaction_up_count, reaction_down_count into v_up, v_down
    from public.listing_stats where listing_id = v_listing;
  perform tests.eq(v_up + v_down, 9::bigint, 'the duplicate race adds exactly one to the stored counts');
  perform tests.ok(
    v_reaction = 'up' and v_up = 9 and v_down = 0,
    'the stored reaction matches its counter after the duplicate race'
  );

  perform dblink_connect('flip1', v_conn);
  perform dblink_connect('flip2', v_conn);
  foreach v_name in array array['flip1', 'flip2'] loop
    perform *
      from dblink(
        v_name,
        format('select set_config(%L, %L, false)', 'request.jwt.claim.sub', v_dup::text)
      ) as t(value text);
    perform *
      from dblink(
        v_name,
        format(
          'select set_config(%L, %L, false)',
          'request.jwt.claims',
          json_build_object('sub', v_dup, 'role', 'authenticated')::text
        )
      ) as t(value text);
    perform dblink_exec(v_name, 'set role authenticated');
  end loop;
  perform dblink_send_query('flip1', format(
    'update public.listing_reactions set reaction = %L where listing_id = %L::uuid',
    'down', v_listing));
  perform dblink_send_query('flip2', format(
    'update public.listing_reactions set reaction = %L where listing_id = %L::uuid',
    'up', v_listing));
  foreach v_name in array array['flip1', 'flip2'] loop
    begin
      perform * from dblink_get_result(v_name) as r(status text);
      v_error := dblink_error_message(v_name);
    exception when others then
      v_error := sqlerrm;
    end;
    if v_error not ilike '%42501%' and v_error not ilike '%permission denied%' then
      perform tests.record(false, 'concurrent reaction change', v_error);
    end if;
    perform dblink_disconnect(v_name);
  end loop;

  select reaction into v_reaction
    from public.listing_reactions
    where listing_id = v_listing and user_id = v_dup;
  select reaction_up_count, reaction_down_count into v_up, v_down
    from public.listing_stats where listing_id = v_listing;
  perform tests.eq(
    (select count(*)::integer from public.listing_reactions where listing_id = v_listing),
    9,
    'a rejected reaction change does not add or remove a row'
  );
  perform tests.eq(v_up + v_down, 9::bigint, 'a rejected reaction change keeps one count per user');
  perform tests.ok(
    v_reaction = 'up' and v_up = 9 and v_down = 0,
    'the permanent like stays up after the rejected change'
  );

  for v_i in 1..8 loop
    v_name := 'gone' || v_i;
    perform dblink_connect(v_name, v_conn);
    perform *
      from dblink(
        v_name,
        format('select set_config(%L, %L, false)', 'request.jwt.claim.sub', v_ids[v_i]::text)
      ) as t(value text);
    perform *
      from dblink(
        v_name,
        format(
          'select set_config(%L, %L, false)',
          'request.jwt.claims',
          json_build_object('sub', v_ids[v_i], 'role', 'authenticated')::text
        )
      ) as t(value text);
    perform dblink_exec(v_name, 'set role authenticated');
  end loop;
  for v_i in 1..8 loop
    perform dblink_send_query(
      'gone' || v_i,
      format('delete from public.listing_reactions where listing_id = %L::uuid', v_listing)
    );
  end loop;
  for v_i in 1..8 loop
    v_name := 'gone' || v_i;
    begin
      perform * from dblink_get_result(v_name) as r(status text);
      v_error := dblink_error_message(v_name);
    exception when others then
      v_error := sqlerrm;
    end;
    if v_error not ilike '%42501%' and v_error not ilike '%permission denied%' then
      perform tests.record(false, 'concurrent reaction removal', v_error);
    end if;
    perform dblink_disconnect(v_name);
  end loop;

  select reaction_up_count, reaction_down_count into v_up, v_down
    from public.listing_stats where listing_id = v_listing;
  perform tests.eq(
    (select count(*)::integer from public.listing_reactions where listing_id = v_listing),
    9,
    'rejected removals leave every permanent like in place'
  );
  perform tests.eq(v_up + v_down, 9::bigint, 'rejected removals do not change the stored counts');
  perform tests.eq(
    (select view_count::text || ',' || contact_count::text || ',' || favorite_count::text || ',' || share_count::text
       from public.listing_stats where listing_id = v_listing),
    '9,4,2,1',
    'concurrent removal does not change the other listing counters'
  );

  delete from auth.users where id = v_owner or id = v_dup or id = any (v_ids);
  commit;
  perform tests.finish();
end;
$$;

call tests.run_reaction_concurrency();
