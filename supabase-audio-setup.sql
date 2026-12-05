-- Run this once in the Supabase SQL Editor.
-- Public site visitors can read, upload, and delete voice notes.

create table if not exists public.voice_recordings (
  id uuid primary key default gen_random_uuid(),
  notebook text not null check (notebook in ('bl', 'ro')),
  object_path text not null unique,
  mime_type text not null check (mime_type like 'audio/%'),
  size_bytes bigint not null check (size_bytes between 1 and 10485760),
  created_at timestamptz not null default now(),
  check (object_path like notebook || '/%')
);

alter table public.voice_recordings enable row level security;
grant select, insert, delete on public.voice_recordings to anon, authenticated;

drop policy if exists "Public can read voice recordings" on public.voice_recordings;
create policy "Public can read voice recordings"
  on public.voice_recordings for select to anon, authenticated
  using (true);

drop policy if exists "Public can add voice recordings" on public.voice_recordings;
create policy "Public can add voice recordings"
  on public.voice_recordings for insert to anon, authenticated
  with check (
    notebook in ('bl', 'ro')
    and object_path like notebook || '/%'
    and mime_type like 'audio/%'
    and size_bytes between 1 and 10485760
  );

drop policy if exists "Public can delete voice recordings" on public.voice_recordings;
create policy "Public can delete voice recordings"
  on public.voice_recordings for delete to anon, authenticated
  using (true);

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('voice-notes', 'voice-notes', true, 10485760, array['audio/*'])
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Public can read voice note files" on storage.objects;
create policy "Public can read voice note files"
  on storage.objects for select to anon, authenticated
  using (bucket_id = 'voice-notes' and (name like 'bl/%' or name like 'ro/%'));

drop policy if exists "Public can upload voice note files" on storage.objects;
create policy "Public can upload voice note files"
  on storage.objects for insert to anon, authenticated
  with check (bucket_id = 'voice-notes' and (name like 'bl/%' or name like 'ro/%'));

drop policy if exists "Public can delete voice note files" on storage.objects;
create policy "Public can delete voice note files"
  on storage.objects for delete to anon, authenticated
  using (bucket_id = 'voice-notes' and (name like 'bl/%' or name like 'ro/%'));
