-- Administrator user-number lookup stays closed to ordinary accounts.
begin;

select tests.set_id('member', tests.create_user('member-number@example.com', 'Member'));
select tests.set_id('target', tests.create_user('target-number@example.com', 'Noura'));
select tests.set_id('other', tests.create_user('other-number@example.com', 'Other'));
select tests.set_id('admin', tests.create_user('admin-number@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));

select tests.set_id('misc', (select id from public.categories where slug = 'miscellaneous'));
select tests.set_id('kw', (select id from public.countries where code = 'KW'));

select tests.login(tests.id('member'));
set role authenticated;
select tests.throws(
  $$ select public.admin_lookup_user_by_number('1') $$,
  'an ordinary account cannot look up users by number',
  '42501'
);
select tests.throws(
  $$ select public.admin_verify_account_by_number(tests.id('target'), '1') $$,
  'an ordinary account cannot verify by user number',
  '42501'
);
select tests.throws(
  $$ select public.admin_user_listings(tests.id('target'), '1', 20, 0) $$,
  'an ordinary account cannot list another account''s advertisements',
  '42501'
);
reset role;

select tests.login(tests.id('target'));
set role authenticated;
with ins as (
  insert into public.listings (category_id, country_id, title, price_kwd)
  values (tests.id('misc'), tests.id('kw'), 'Camry', 10)
  returning id
)
select tests.set_id('target_listing', id) from ins;
reset role;

select tests.login(tests.id('other'));
set role authenticated;
with ins as (
  insert into public.listings (category_id, country_id, title, price_kwd)
  values (tests.id('misc'), tests.id('kw'), 'Other car', 20)
  returning id
)
select tests.set_id('other_listing', id) from ins;
reset role;

select tests.login(tests.id('admin'));
set role authenticated;

do $$
declare
  v_number bigint;
  v_other bigint;
  v_padded text;
  v_found jsonb;
  v_page jsonb;
  v_verified jsonb;
  v_again jsonb;
begin
  select user_number into v_number from public.profiles where id = tests.id('target');
  select user_number into v_other from public.profiles where id = tests.id('other');
  v_padded := lpad(v_number::text, char_length(v_number::text) + 2, '0');

  v_found := public.admin_lookup_user_by_number(v_number::text);
  perform tests.eq((v_found->>'id')::uuid, tests.id('target'), 'the exact user number returns that account');
  perform tests.eq((v_found->>'display_name'), 'Noura', 'the account name belongs to that number');
  perform tests.eq((v_found->>'listing_count')::integer, 1, 'the listing count is only that account');

  v_found := public.admin_lookup_user_by_number(v_padded);
  perform tests.eq((v_found->>'id')::uuid, tests.id('target'), 'leading zeros still match the stored number');

  perform tests.ok(
    public.admin_lookup_user_by_number((v_number + 900000)::text) is null,
    'an unknown user number returns no account'
  );

  v_page := public.admin_user_listings(tests.id('target'), v_number::text, 20, 0);
  perform tests.eq((v_page->>'total')::integer, 1, 'the selected account has its own listing');
  perform tests.eq(v_page->'listings'->0->>'title', 'Camry', 'the listing title belongs to the selected account');
  perform tests.eq(
    (v_page->'listings'->0->>'id')::uuid,
    tests.id('target_listing'),
    'the listing id belongs to the selected account'
  );

  v_page := public.admin_user_listings(tests.id('other'), v_number::text, 20, 0);
  perform tests.eq((v_page->>'total')::integer, 0, 'a mismatched id and number returns no advertisements');

  v_page := public.admin_user_listings(tests.id('other'), v_other::text, 20, 0);
  perform tests.eq(v_page->'listings'->0->>'title', 'Other car', 'the other account keeps its own advertisement');

  v_verified := public.admin_verify_account_by_number(tests.id('target'), v_number::text);
  perform tests.eq((v_verified->>'is_verified')::boolean, true, 'an administrator can verify the matching account');
  perform tests.eq((v_verified->>'already_verified')::boolean, false, 'the first confirmation is a new verification');
  perform tests.eq(
    (select is_verified from public.profiles where id = tests.id('target')),
    true,
    'the verified flag is stored on that account'
  );
  perform tests.ok(
    exists (
      select 1
      from public.admin_audit_logs
      where admin_id = tests.id('admin')
        and action = 'profile_verified_by_number'
        and entity_id = tests.id('target')
        and details->>'user_number' = v_number::text
    ),
    'the audit log records the administrator, the account, and the user number'
  );
  perform tests.eq(
    (select is_verified from public.profiles where id = tests.id('other')),
    false,
    'another account is not verified'
  );

  v_again := public.admin_verify_account_by_number(tests.id('target'), v_number::text);
  perform tests.eq((v_again->>'already_verified')::boolean, true, 'a verified account is not verified again');
  perform tests.eq(
    (
      select count(*)::integer
      from public.admin_audit_logs
      where action = 'profile_verified_by_number'
        and entity_id = tests.id('target')
    ),
    1,
    'the second confirmation does not add another audit row'
  );
end
$$;

reset role;

rollback;
