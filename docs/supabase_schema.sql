-- =====================================================================
-- UAS Mobile Programming — Pomodoro (Rizal Suryawan, NIM 241011750067)
-- Skema Supabase: jalankan di SQL Editor proyek Supabase kamu.
-- Aman diulang (IF NOT EXISTS). RLS: tiap user hanya akses datanya sendiri.
-- =====================================================================

-- Profil pengguna (terhubung ke auth.users bawaan Supabase)
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  email text,
  display_name text,
  created_at timestamptz not null default now()
);

-- Sesi Pomodoro yang sudah selesai
create table if not exists public.pomodoro_sessions (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  mode text not null check (mode in ('focus', 'shortBreak', 'longBreak')),
  planned_duration_seconds int not null default 0,
  actual_duration_seconds int not null default 0,
  completed boolean not null default false,
  finished_at timestamptz not null default now(),
  latitude double precision,
  longitude double precision,
  location_label text,
  created_at timestamptz not null default now()
);

-- Tugas belajar (CRUD menu Tugas)
create table if not exists public.tasks (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  title text not null,
  notes text not null default '',
  is_done boolean not null default false,
  estimated_pomodoros int not null default 1,
  completed_pomodoros int not null default 0,
  created_at timestamptz not null default now()
);

-- Token FCM perangkat (untuk demo push dari Firebase Console / server)
create table if not exists public.device_tokens (
  id bigint generated always as identity primary key,
  user_id uuid references auth.users (id) on delete cascade,
  token text not null unique,
  platform text not null default 'android',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- =====================================================================
-- Row Level Security (RLS) — anon key aman karena tiap user terisolasi
-- =====================================================================
alter table public.profiles enable row level security;
alter table public.pomodoro_sessions enable row level security;
alter table public.tasks enable row level security;
alter table public.device_tokens enable row level security;

drop policy if exists "profiles: owner all" on public.profiles;
create policy "profiles: owner all" on public.profiles
  for all
  using (auth.uid() = id)
  with check (auth.uid() = id);

drop policy if exists "sessions: owner all" on public.pomodoro_sessions;
create policy "sessions: owner all" on public.pomodoro_sessions
  for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "tasks: owner all" on public.tasks;
create policy "tasks: owner all" on public.tasks
  for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "device_tokens: owner all" on public.device_tokens;
create policy "device_tokens: owner all" on public.device_tokens
  for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- =====================================================================
-- Cara pakai di aplikasi:
--   flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
--               --dart-define=SUPABASE_ANON_KEY=eyJhbGciOi...
-- Tanpa kedua define ini, aplikasi berjalan dalam mode demo lokal
-- (Auth & data di perangkat saja) — tetap bisa didemokan offline.
-- =====================================================================

-- Foto profil, hanya pemilik yang dapat mengakses berkas.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('ritme-avatars','ritme-avatars',false,2097152,array['image/jpeg','image/png'])
on conflict(id) do nothing;
drop policy if exists "ritme avatar owner" on storage.objects;
create policy "ritme avatar owner" on storage.objects for all to authenticated
using (bucket_id='ritme-avatars' and name=auth.uid()::text || '/avatar')
with check (bucket_id='ritme-avatars' and name=auth.uid()::text || '/avatar');
