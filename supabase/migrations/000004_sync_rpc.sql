create or replace function public.pt3_record_sync_receipt(
  p_client_mutation_id uuid,
  p_idempotency_key text,
  p_entity_type text,
  p_entity_client_id uuid,
  p_operation text,
  p_result_status text,
  p_result_hash text default null
)
returns public.sync_mutation_receipts
language plpgsql
security invoker
as $$
declare
  v_receipt public.sync_mutation_receipts;
begin
  insert into public.sync_mutation_receipts (
    user_id,
    client_mutation_id,
    idempotency_key,
    entity_type,
    entity_client_id,
    operation,
    applied_at,
    result_status,
    result_hash
  )
  values (
    auth.uid(),
    p_client_mutation_id,
    p_idempotency_key,
    p_entity_type,
    p_entity_client_id,
    p_operation,
    now(),
    p_result_status,
    p_result_hash
  )
  on conflict (user_id, idempotency_key)
  do update set
    applied_at = excluded.applied_at,
    result_status = excluded.result_status,
    result_hash = excluded.result_hash
  returning * into v_receipt;

  return v_receipt;
end;
$$;
