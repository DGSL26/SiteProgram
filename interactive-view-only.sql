-- Enable the Interactive view only permission.
-- Interactive view only can read all project data but must never write project data.

ALTER TABLE public.project_members
  DROP CONSTRAINT IF EXISTS project_members_role_check;
ALTER TABLE public.project_members
  ADD CONSTRAINT project_members_role_check
  CHECK (role IN ('admin', 'editor', 'viewer', 'phone_viewer', 'interactive_viewer'));

DO $$
DECLARE
  table_name text;
  policy_base text;
  member_check text;
  project_tables text[] := ARRAY[
    'subcontractors',
    'schedule_tasks',
    'task_dependencies',
    'schedule_sequences',
    'schedule_branches',
    'schedule_recipients',
    'project_holidays',
    'schedule_import_warnings',
    'schedule_issues',
    'phone_registration_email_history',
    'siteprogram_audit_log'
  ];
BEGIN
  FOREACH table_name IN ARRAY project_tables LOOP
    IF to_regclass(format('public.%I', table_name)) IS NULL THEN
      CONTINUE;
    END IF;

    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', table_name);
    policy_base := 'interactive_view_only_' || table_name;
    member_check := format(
      'EXISTS (SELECT 1 FROM public.project_members AS member WHERE member.project_id = %I.project_id AND member.user_id = (SELECT auth.uid()) AND member.role IN (''admin'', ''editor''))',
      table_name
    );

    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', policy_base || '_insert', table_name);
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', policy_base || '_update', table_name);
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', policy_base || '_delete', table_name);

    EXECUTE format('CREATE POLICY %I ON public.%I AS RESTRICTIVE FOR INSERT TO authenticated WITH CHECK (%s)', policy_base || '_insert', table_name, member_check);
    EXECUTE format('CREATE POLICY %I ON public.%I AS RESTRICTIVE FOR UPDATE TO authenticated USING (%s) WITH CHECK (%s)', policy_base || '_update', table_name, member_check, member_check);
    EXECUTE format('CREATE POLICY %I ON public.%I AS RESTRICTIVE FOR DELETE TO authenticated USING (%s)', policy_base || '_delete', table_name, member_check);
  END LOOP;
END $$;
