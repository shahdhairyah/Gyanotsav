-- Complete least-privilege write policies required by the invoker RPCs.
create policy "registration audit own" on public.gy_audit_logs for insert to authenticated with check(actor_id=(select auth.uid()));
create policy "pass issue staff" on public.gy_passes for insert to authenticated with check(public.gy_is_staff());
create policy "gate scan staff insert" on public.gy_gate_scans for insert to authenticated with check(scanned_by=(select auth.uid()) and public.gy_is_staff());
create policy "team captain member management" on public.gy_team_members for insert to authenticated with check(exists(select 1 from public.gy_teams t where t.id=team_id and t.captain_user_id=(select auth.uid())));
create policy "team captain member update" on public.gy_team_members for update to authenticated using(exists(select 1 from public.gy_teams t where t.id=team_id and t.captain_user_id=(select auth.uid())) or public.gy_is_staff()) with check(exists(select 1 from public.gy_teams t where t.id=team_id and t.captain_user_id=(select auth.uid())) or public.gy_is_staff());
grant insert on public.gy_registrations,public.gy_teams,public.gy_team_members,public.gy_audit_logs to authenticated;
grant insert on public.gy_passes,public.gy_gate_scans to authenticated;
grant update on public.gy_registrations to authenticated;
grant update on public.gy_teams,public.gy_team_members to authenticated;
