-- Secure Gyanotsav workflow RPCs. Deploy only to the dedicated Gyanotsav project.
create or replace function public.gy_submit_registration(
 p_event_id uuid,p_pass_type_id uuid,p_registration_kind text,p_full_name text,p_email text,p_phone text default null,p_college_id uuid default null,p_answers jsonb default '{}'::jsonb
) returns uuid language plpgsql security invoker set search_path=public as $$
declare v_id uuid; v_mode public.gy_approval_mode; v_price bigint;
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 if p_registration_kind not in ('individual','team','college') then raise exception 'Invalid registration kind'; end if;
 select approval_mode,price_paise into v_mode,v_price from public.gy_pass_types where id=p_pass_type_id and event_id=p_event_id and is_active=true;
 if not found then raise exception 'Pass type unavailable'; end if;
 insert into public.gy_registrations(event_id,user_id,pass_type_id,registration_kind,college_id,status,payment_status,full_name,email,phone,answers)
 values(p_event_id,auth.uid(),p_pass_type_id,p_registration_kind,p_college_id,
 case when v_mode='automatic' and v_price=0 then 'approved'::public.gy_registration_status else 'pending'::public.gy_registration_status end,
 case when v_price=0 then 'not_required'::public.gy_payment_status else 'pending'::public.gy_payment_status end,
 trim(p_full_name),lower(trim(p_email)),nullif(trim(p_phone),''),coalesce(p_answers,'{}'::jsonb)) returning id into v_id;
 insert into public.gy_audit_logs(actor_id,action,entity_type,entity_id,metadata) values(auth.uid(),'registration.submitted','registration',v_id,jsonb_build_object('kind',p_registration_kind));
 return v_id;
end $$;
create or replace function public.gy_review_registration(p_registration_id uuid,p_decision text) returns void language plpgsql security invoker set search_path=public as $$
begin
 if not public.gy_is_staff() then raise exception 'Staff permission required'; end if;
 if p_decision not in ('approved','rejected','waitlisted') then raise exception 'Invalid decision'; end if;
 update public.gy_registrations set status=p_decision::public.gy_registration_status,reviewed_by=auth.uid(),reviewed_at=now(),updated_at=now() where id=p_registration_id;
 if not found then raise exception 'Registration not found'; end if;
 insert into public.gy_audit_logs(actor_id,action,entity_type,entity_id,metadata) values(auth.uid(),'registration.reviewed','registration',p_registration_id,jsonb_build_object('decision',p_decision));
end $$;
create or replace function public.gy_issue_pass(p_registration_id uuid,p_user_id uuid,p_token_hash text) returns uuid language plpgsql security invoker set search_path=public as $$
declare v_pass uuid; v_type uuid;
begin
 if not (public.gy_has_role('admin') or public.gy_has_role('super_admin') or public.gy_has_role('coordinator')) then raise exception 'Coordinator permission required'; end if;
 if not exists(select 1 from public.gy_registrations where id=p_registration_id and status='approved' and payment_status in ('not_required','paid')) then raise exception 'Registration is not eligible for a pass'; end if;
 select pass_type_id into v_type from public.gy_registrations where id=p_registration_id;
 insert into public.gy_passes(registration_id,user_id,pass_type_id,token_hash) values(p_registration_id,p_user_id,v_type,p_token_hash) returning id into v_pass;
 insert into public.gy_audit_logs(actor_id,action,entity_type,entity_id) values(auth.uid(),'pass.issued','pass',v_pass);
 return v_pass;
end $$;
create or replace function public.gy_record_gate_scan(p_token_hash text,p_session_id uuid,p_gate_name text) returns jsonb language plpgsql security invoker set search_path=public as $$
declare v_pass public.gy_passes%rowtype; v_scan uuid;
begin
 if not (public.gy_has_role('gate_staff') or public.gy_has_role('coordinator') or public.gy_has_role('admin') or public.gy_has_role('super_admin')) then raise exception 'Gate staff permission required'; end if;
 select * into v_pass from public.gy_passes where token_hash=p_token_hash and status='active' for update;
 if not found then return jsonb_build_object('status','denied','reason','invalid_or_inactive_pass'); end if;
 if not exists(select 1 from public.gy_registrations r where r.id=v_pass.registration_id and r.status='approved' and r.payment_status in ('not_required','paid')) then return jsonb_build_object('status','denied','reason','registration_not_eligible'); end if;
 if p_session_id is not null and not exists(select 1 from public.gy_pass_session_access where pass_id=v_pass.id and session_id=p_session_id) then return jsonb_build_object('status','denied','reason','session_not_included'); end if;
 begin
  insert into public.gy_gate_scans(pass_id,session_id,gate_name,scanned_by,result) values(v_pass.id,p_session_id,p_gate_name,auth.uid(),'accepted') returning id into v_scan;
  return jsonb_build_object('status','accepted','scan_id',v_scan,'pass_id',v_pass.id);
 exception when unique_violation then
  insert into public.gy_gate_scans(pass_id,session_id,gate_name,scanned_by,result) values(v_pass.id,p_session_id,p_gate_name,auth.uid(),'duplicate');
  return jsonb_build_object('status','duplicate','pass_id',v_pass.id);
 end;
end $$;
revoke all on function public.gy_submit_registration(uuid,uuid,text,text,text,text,uuid,jsonb) from public,anon;
grant execute on function public.gy_submit_registration(uuid,uuid,text,text,text,text,uuid,jsonb) to authenticated;
revoke all on function public.gy_review_registration(uuid,text) from public,anon;
grant execute on function public.gy_review_registration(uuid,text) to authenticated;
revoke all on function public.gy_issue_pass(uuid,uuid,text) from public,anon;
grant execute on function public.gy_issue_pass(uuid,uuid,text) to authenticated;
revoke all on function public.gy_record_gate_scan(text,uuid,text) from public,anon;
grant execute on function public.gy_record_gate_scan(text,uuid,text) to authenticated;
