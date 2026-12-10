-- Run once in the SiteProgram Supabase project before deploying this app update.
alter table public.schedule_tasks
  add column if not exists hide_from_pdf boolean not null default false;