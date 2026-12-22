grant usage on schema public to service_role;
grant select, insert, update, delete on all tables in schema public to service_role;
grant usage, select, update on all sequences in schema public to service_role;

alter default privileges in schema public
  grant select, insert, update, delete on tables to service_role;
alter default privileges in schema public
  grant usage, select, update on sequences to service_role;

revoke insert, update, delete, truncate on public.admin_roles from service_role;
grant select on public.admin_roles to service_role;
revoke update, delete, truncate on public.admin_audit_logs from service_role;
revoke update, delete, truncate on public.system_health_logs from service_role;

insert into public.app_config (key, value, description)
values
  ('finance_news_enabled', 'true'::jsonb, 'Whether the Finance News Feed is available in the public app.'),
  ('market_watch_enabled', 'true'::jsonb, 'Whether Live Market Watch and Charts are available in the public app.'),
  ('suggestions_enabled', 'true'::jsonb, 'Whether Smart Suggestions are available in the public app.'),
  ('ai_chatbot_enabled', 'true'::jsonb, 'Whether the AI Finance Assistant is available in the public app.'),
  ('budget_planner_enabled', 'true'::jsonb, 'Whether the Budget Planner is available in the public app.'),
  ('refund_tracker_enabled', 'true'::jsonb, 'Whether the Refunds and Interest Tracker is available in the public app.'),
  ('autopay_reminders_enabled', 'true'::jsonb, 'Whether Auto-Debit and Autopay Reminders are available in the public app.'),
  ('bank_import_enabled', 'true'::jsonb, 'Whether Bank Statement Import and PDF Analysis are available in the public app.'),
  ('sms_autodetect_enabled', 'true'::jsonb, 'Whether SMS and Notification Auto-Detect is available in the public app.'),
  ('emergency_payments_enabled', 'true'::jsonb, 'Whether Emergency Payments are available in the public app.'),
  ('calendar_view_enabled', 'true'::jsonb, 'Whether Calendar View is available in the public app.'),
  ('investments_enabled', 'true'::jsonb, 'Whether Investments and Portfolio are available in the public app.'),
  ('cloud_sync_enabled', 'true'::jsonb, 'Whether Cloud Sync is available in the public app.')
on conflict (key) do nothing;