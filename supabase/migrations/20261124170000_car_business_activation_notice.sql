-- Tell the owner when an administrator creates an active dealership or
-- rental office, or approves an official agency. Pending, rejected,
-- suspended, deleted, and restored rows do not get the new-business message.
-- The inbox row is written by private.notify. Push uses the existing
-- dispatcher. A delivery failure does not undo the business.
-- Not applied from the app. Do not run supabase db push from this change.

create or replace function private.notify_car_business_activated()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row jsonb := to_jsonb(new);
  v_old jsonb := case when tg_op = 'UPDATE' then to_jsonb(old) else null end;
  v_title_en text;
  v_title_ar text;
  v_body_en text;
  v_body_ar text;
begin
  if new.owner_id is null or new.status is distinct from 'active' then
    return new;
  end if;
  if v_row ? 'deleted_at' and nullif(v_row ->> 'deleted_at', '') is not null then
    return new;
  end if;

  if tg_op = 'INSERT' then
    if new.kind not in ('dealership', 'rental')
      or new.approval_status is distinct from 'not_required' then
      return new;
    end if;
  elsif tg_op = 'UPDATE' then
    if v_old is not null
      and v_old ? 'deleted_at'
      and nullif(v_old ->> 'deleted_at', '') is not null then
      return new;
    end if;
    if new.kind is distinct from 'agency'
      or new.approval_status is distinct from 'approved'
      or v_old ->> 'approval_status' = 'approved' then
      return new;
    end if;
  else
    return new;
  end if;

  if new.kind = 'dealership' then
    v_title_ar := 'تم تفعيل مكتب السيارات';
    v_body_ar := 'مبروك ، تم إضافة مكتب سيارات إلى حسابك في السور. تقدر الحين تدير مكتبك وتنشر سياراتك مجاناً وبدون حد أقصى.';
    v_title_en := 'Your car dealership is active';
    v_body_en := 'Congratulations, a car dealership was added to your ALSOOR account. You can now manage your office and publish your cars for free, with no limit.';
  elsif new.kind = 'agency' then
    v_title_ar := 'تم تفعيل وكالة السيارات';
    v_body_ar := 'مبروك ، تم إضافة وكالة سيارات إلى حسابك في السور. تقدر الحين تدير وكالتك وتنشر سياراتك مجاناً وبدون حد أقصى.';
    v_title_en := 'Your car agency is active';
    v_body_en := 'Congratulations, a car agency was added to your ALSOOR account. You can now manage your agency and publish your cars for free, with no limit.';
  elsif new.kind = 'rental' then
    v_title_ar := 'تم تفعيل مكتب التأجير';
    v_body_ar := 'مبروك ، تم إضافة مكتب تأجير سيارات إلى حسابك في السور. تقدر الحين تدير مكتبك وتنشر سيارات التأجير مجاناً وبدون حد أقصى.';
    v_title_en := 'Your rental office is active';
    v_body_en := 'Congratulations, a car rental office was added to your ALSOOR account. You can now manage your office and publish rental cars for free, with no limit.';
  else
    return new;
  end if;

  begin
    perform private.notify(
      p_user_id := new.owner_id,
      p_type := 'account_status',
      p_title_en := v_title_en,
      p_title_ar := v_title_ar,
      p_body_en := v_body_en,
      p_body_ar := v_body_ar,
      p_data := jsonb_build_object('kind', new.kind),
      p_entity_type := 'car_business',
      p_entity_id := new.id,
      p_dedupe_key := 'car-business-created:' || new.id::text
    );
  exception
    when others then
      raise warning 'car_business_notice_skipped: %', sqlerrm;
  end;
  return new;
end
$$;

revoke all on function private.notify_car_business_activated() from public, anon, authenticated;

drop trigger if exists car_businesses_activation_notice on public.car_businesses;
create trigger car_businesses_activation_notice
  after insert or update on public.car_businesses
  for each row
  execute function private.notify_car_business_activated();

do $$
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    raise notice 'supabase_realtime publication not found; skipping Realtime setup.';
    return;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'car_businesses'
  ) then
    alter publication supabase_realtime add table public.car_businesses;
  end if;
end
$$;
