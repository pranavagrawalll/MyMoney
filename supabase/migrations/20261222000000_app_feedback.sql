create table if not exists public.app_feedback (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  feedback_type text not null check (feedback_type in (
    'Bug Report', 'Feature Request', 'UI/UX Suggestion', 'General Feedback'
  )),
  rating smallint check (rating is null or rating between 1 and 5),
  title text not null check (char_length(btrim(title)) between 3 and 120),
  message text not null check (char_length(btrim(message)) between 10 and 5000),
  contact_email text check (contact_email is null or char_length(contact_email) <= 254),
  attachment_path text,
  created_at timestamptz not null default now(),
  constraint app_feedback_attachment_owner_path check (
    attachment_path is null or attachment_path like user_id::text || '/%'
  )
);

create index if not exists app_feedback_created_at_idx
  on public.app_feedback (created_at desc);
create index if not exists app_feedback_user_id_idx
  on public.app_feedback (user_id, created_at desc);

alter table public.app_feedback enable row level security;
revoke all on public.app_feedback from public, anon, authenticated;
grant insert (
  id,
  user_id,
  feedback_type,
  rating,
  title,
  message,
  contact_email,
  attachment_path
) on public.app_feedback to authenticated;
grant all on public.app_feedback to service_role;

drop policy if exists "users submit their own feedback" on public.app_feedback;
create policy "users submit their own feedback"
  on public.app_feedback for insert to authenticated
  with check (
    auth.uid() = user_id
    and (contact_email is null or char_length(contact_email) <= 254)
    and (
      attachment_path is null
      or attachment_path like auth.uid()::text || '/%'
    )
  );

-- There is deliberately no SELECT policy for authenticated users.
-- The developer reads submissions using the Supabase dashboard/service role.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'app-feedback-attachments',
  'app-feedback-attachments',
  false,
  3145728,
  array['image/png', 'image/jpeg', 'image/webp']
)
on conflict (id) do update set
  public = false,
  file_size_limit = 3145728,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "users upload their own feedback attachments" on storage.objects;
create policy "users upload their own feedback attachments"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'app-feedback-attachments'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- Attachments are private and are not readable through an authenticated client.
-- The developer/admin accesses them using the service role.