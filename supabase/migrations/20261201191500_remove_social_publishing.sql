-- Remove the automated Instagram and TikTok publishing system.
-- Accounts, listings, likes, favorites, messages, and other user data stay.

do $$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.unschedule(job.jobid)
    from cron.job as job
    where job.jobname = 'alsoor-social-publish';
  end if;
end
$$;

drop trigger if exists listings_social_publish on public.listings;
drop trigger if exists listing_media_social_publish on public.listing_media;

drop function if exists private.dispatch_social_publish();
drop function if exists private.enqueue_social_publish(uuid);
drop function if exists private.listings_social_publish();
drop function if exists private.listing_media_social_publish();
drop function if exists public.social_publishing_dashboard();
drop function if exists public.social_set_platform_enabled(text, boolean);
drop function if exists public.social_cancel_job(uuid);
drop function if exists public.social_retry_job(uuid);
drop function if exists public.service_claim_social_jobs(integer);
drop function if exists public.service_notify_social_authorization(text);

drop table if exists public.social_publish_jobs;
drop table if exists public.social_oauth_states;
drop table if exists public.social_credentials;
drop table if exists public.social_accounts;
drop table if exists public.social_settings;

do $$
begin
  if to_regprocedure('vault.delete_secret(uuid)') is not null then
    perform vault.delete_secret(secret.id)
    from vault.secrets as secret
    where secret.name in ('social_publish_url', 'social_publish_bearer');
  end if;
end
$$;
