-- 27 Des 2026: Owner/Finance bisa membatalkan penolakan pengajuan (kembali ke "menunggu") dengan alasan tercatat.
create or replace function public.hr_reopen(p_id text, p_reason text)
returns void language plpgsql security definer set search_path to 'public' as $$
declare r jsonb; me text := public.my_staff_id(); why text := btrim(coalesce(p_reason, ''));
begin
  if public.my_role() not in ('owner','finance') then raise exception 'Hanya Owner atau Finance yang bisa membatalkan penolakan.'; end if;
  if length(why) < 3 then raise exception 'Tulis alasan pembatalan penolakan.'; end if;
  select data into r from docs where col = 'requests' and id = p_id for update;
  if r is null then raise exception 'Pengajuan tidak ditemukan.'; end if;
  if r->>'status' <> 'ditolak' then raise exception 'Hanya pengajuan berstatus ditolak yang bisa dibuka lagi.'; end if;
  update docs set data = (data - 'decidedBy' - 'decidedAt' - 'note' - 'code')
      || jsonb_build_object('status', 'menunggu',
           'reopen', coalesce(data->'reopen', '[]'::jsonb) || jsonb_build_array(jsonb_build_object(
             'by', me, 'at', (extract(epoch from now())*1000)::bigint, 'reason', left(why, 200),
             'prevBy', r->'decidedBy', 'prevAt', r->'decidedAt', 'prevNote', r->'note')))
  where col = 'requests' and id = p_id;
end $$;
revoke all on function public.hr_reopen(text, text) from public, anon;
grant execute on function public.hr_reopen(text, text) to authenticated;
