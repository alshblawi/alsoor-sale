-- Banners, notification campaigns, scheduled jobs and service RPCs.
begin;

select tests.set_id('alice', tests.create_user('alice@example.com', 'Alice'));
select tests.set_id('bob', tests.create_user('bob@example.com', 'Bob'));
select tests.set_id('admin', tests.create_user('admin@example.com', 'Admin'));
insert into private.admin_users (user_id) values (tests.id('admin'));
update public.profiles set country_id = (select id from public.countries where code = 'KW') where id = tests.id('alice');
update public.profiles set country_id = (select id from public.countries where code = 'AE') where id = tests.id('bob');

-- Banners ---------------------------------------------------------------------------
select tests.login(tests.id('alice'));
set role authenticated;
select tests.throws($$ insert into public.banners (title, image_path_en, placement, starts_at, ends_at)
                       values ('Ad', 'a.jpg', 'home_top', now(), now() + interval '1 day') $$,
  'non-admins cannot create banners', '42501');
select tests.throws($$ select * from public.admin_banner_performance(current_date, current_date) $$,
  'non-admins cannot read banner analytics', '42501');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
with b as (insert into public.banners (title, image_path_en, placement, starts_at, ends_at, priority)
           values ('Summer sale', 'home/summer.jpg', 'home_top', now() - interval '1 hour', now() + interval '1 day', 10)
           returning id)
select tests.set_id('banner', id) from b;
insert into public.banners (title, image_path_en, placement, starts_at, ends_at)
values ('Next month', 'home/next.jpg', 'home_top', now() + interval '30 days', now() + interval '40 days');
select tests.throws($$ insert into public.banners (title, image_path_en, placement, starts_at, ends_at)
                       values ('Bad dates', 'x.jpg', 'home_top', now(), now() - interval '1 day') $$,
  'banner end must follow start', '23514');
reset role;

select tests.logout();
set role anon;
select tests.eq((select count(*)::integer from public.get_banners('home_top')), 1, 'only live banners are served');
select tests.eq((select count(*)::integer from public.banners), 1, 'scheduled banners are hidden until they start');
select public.record_banner_event(tests.id('banner'), 'impression');
select public.record_banner_event(tests.id('banner'), 'impression');
select public.record_banner_event(tests.id('banner'), 'click');
select tests.throws($$ select * from public.banner_daily_stats $$, 'banner stats are not readable anonymously', '42501');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
select tests.ok((select impressions = 2 and clicks = 1 and ctr = 50.00
                 from public.admin_banner_performance(current_date, current_date) where banner_id = tests.id('banner')),
  'impressions, clicks and CTR are reported');
reset role;

-- Campaigns -----------------------------------------------------------------------------
select tests.login(tests.id('alice'));
set role authenticated;
select tests.throws($$ insert into public.notification_campaigns (name, title_en, title_ar) values ('x', 'x', 'x') $$,
  'non-admins cannot create campaigns', '42501');
reset role;

select tests.login(tests.id('admin'));
set role authenticated;
with c as (insert into public.notification_campaigns (name, title_en, title_ar, target_country_ids, scheduled_at, status)
           values ('Kuwait launch', 'Welcome to forsale', 'مرحبًا بك في forsale',
                   array[(select id from public.countries where code = 'KW')], now() - interval '1 minute', 'scheduled')
           returning id)
select tests.set_id('campaign', id) from c;
select tests.throws($$ update public.notification_campaigns set status = 'sent' where id = tests.id('campaign') $$,
  'campaign delivery status is server-controlled', '42501');
select tests.lives($$ insert into public.notification_campaigns (name, title_en, title_ar, deep_link)
                      values ('Deep link', 'x', 'x', 'forsale://listing/123') $$,
  'campaign deep links accept the forsale:// scheme');
select tests.throws($$ insert into public.notification_campaigns (name, title_en, title_ar, deep_link)
                       values ('Bad link', 'x', 'x', 'javascript:alert(1)') $$,
  'unsafe deep links are rejected', '23514');
reset role;

select tests.ok(private.dispatch_due_campaigns() >= 1, 'due campaigns are dispatched');
select tests.ok(exists (select 1 from public.notifications where user_id = tests.id('alice') and campaign_id = tests.id('campaign')),
  'targeted users receive the campaign');
select tests.ok(not exists (select 1 from public.notifications where user_id = tests.id('bob') and campaign_id = tests.id('campaign')),
  'users outside the target country are skipped');
select tests.eq((select status::text from public.notification_campaigns where id = tests.id('campaign')), 'sent',
  'campaign marked sent');
select tests.eq(private.dispatch_due_campaigns(), 0, 'sent campaigns are not re-sent');

-- Scheduled jobs ------------------------------------------------------------------------
select tests.set_id('soon', tests.create_live_listing(tests.id('alice'), 'Expiring soon'));
update public.listings set expires_at = now() + interval '2 hours' where id = tests.id('soon');
select tests.eq(private.notify_expiring_listings(), 1, 'sellers are reminded before expiry');
select tests.eq(private.notify_expiring_listings(), 0, 'expiry reminders are sent once');

select tests.set_id('co', tests.create_approved_company(tests.id('alice'), 'alice-co'));
update public.companies set license_expires_at = now() + interval '10 days' where id = tests.id('co');
select tests.eq(private.notify_company_license_expiry(), 1, 'owners are warned about license expiry');

insert into public.company_ownership_transfers (company_id, from_user_id, to_user_id, expires_at)
values (tests.id('co'), tests.id('alice'), tests.id('bob'), now() - interval '1 minute');
select tests.eq(private.expire_ownership_transfers(), 1, 'stale transfer requests expire');

select tests.ok(private.housekeeping() ? 'rate_limits', 'housekeeping runs');
select private.rollup_platform_daily_stats(current_date);
select tests.eq((select new_users from public.platform_daily_stats where day = current_date), 3,
  'daily platform stats roll up');

-- Service-only RPCs ------------------------------------------------------------------------
insert into private.storage_cleanup_queue (bucket_id, object_name, reason) values ('listing-images', 'x/1.jpg', 'test');
select tests.login(tests.id('alice'));
set role authenticated;
select tests.throws($$ select * from public.service_claim_storage_cleanup() $$,
  'clients cannot claim storage cleanup', '42501');
reset role;
select tests.login_service();
set role service_role;
select tests.eq((select count(*)::integer from public.service_claim_storage_cleanup()), 1,
  'service role claims storage cleanup');
select tests.eq(public.service_complete_storage_cleanup(array(select id from public.service_claim_storage_cleanup())), 1,
  'service role completes storage cleanup');
select tests.throws($$ select * from private.storage_cleanup_queue $$,
  'even the service role reaches private tables only through RPCs', '42501');
reset role;

select tests.finish();
rollback;
