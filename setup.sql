-- قعدتنا: إعداد Supabase
-- شغّل الملف دا مرة واحدة من SQL Editor في Supabase.
-- الجدول مقفول تماماً: محدش يقدر يقراه أو يكتب فيه مباشرة.
-- الصفحة بتوصل له بس من خلال الـ3 functions تحت، ولازم تبعت كود القعدة.

-- 1) الجدول: كل صف = حاجة محفوظة في قعدة معينة
create table if not exists public.qadetna_rows (
  room       text        not null,
  key        text        not null,
  value      jsonb       not null,
  updated_at timestamptz not null default now(),
  primary key (room, key)
);

alter table public.qadetna_rows enable row level security;
-- مفيش policies عن قصد: مفيش وصول مباشر للجدول

-- 2) قراية كل حاجة في قعدة
create or replace function public.q_get(p_room text)
returns table (key text, value jsonb)
language sql security definer set search_path = public as $$
  select r.key, r.value
  from public.qadetna_rows r
  where r.room = p_room
    and p_room ~ '^[A-Za-z0-9]{12,40}$';
$$;

-- 3) حفظ أو تعديل حاجة
create or replace function public.q_put(p_room text, p_key text, p_value jsonb)
returns void
language plpgsql security definer set search_path = public as $$
begin
  if p_room !~ '^[A-Za-z0-9]{12,40}$' then raise exception 'bad room'; end if;
  if length(p_key) > 80 or length(p_value::text) > 5000 then raise exception 'too big'; end if;
  insert into public.qadetna_rows (room, key, value)
  values (p_room, p_key, p_value)
  on conflict (room, key) do update
    set value = excluded.value, updated_at = now();
end $$;

-- 4) مسح حاجة
create or replace function public.q_del(p_room text, p_key text)
returns void
language sql security definer set search_path = public as $$
  delete from public.qadetna_rows where room = p_room and key = p_key;
$$;

-- 5) الصلاحيات: الصفحة تقدر تشغّل الـfunctions بس
revoke all on table public.qadetna_rows from anon, authenticated;
revoke all on function public.q_get(text)              from public;
revoke all on function public.q_put(text, text, jsonb) from public;
revoke all on function public.q_del(text, text)        from public;
grant execute on function public.q_get(text)              to anon, authenticated;
grant execute on function public.q_put(text, text, jsonb) to anon, authenticated;
grant execute on function public.q_del(text, text)        to anon, authenticated;
