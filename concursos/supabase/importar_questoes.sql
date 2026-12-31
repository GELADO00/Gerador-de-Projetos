-- Cadastra um lote de questões de múltipla escolha de uma prova.
-- Cada item: {"n":nº, "a":assunto, "d":dificuldade, "g":letra correta ou "*" (anulada),
--             "e":enunciado, "o":[alternativas], "i":caminho da imagem (opcional)}
create function public.importar_questoes(p_prova bigint, p_materia text, p_questoes jsonb, p_texto bigint default null)
returns int language plpgsql security invoker set search_path = '' as $$
declare q jsonb; v_mat bigint; v_ass bigint; v_q bigint; n int := 0;
begin
  insert into public.materias (nome) values (p_materia) on conflict (nome) do nothing;
  select id into v_mat from public.materias where nome = p_materia;
  for q in select * from jsonb_array_elements(p_questoes) loop
    insert into public.assuntos (materia_id, nome) values (v_mat, q->>'a') on conflict do nothing;
    select id into v_ass from public.assuntos where materia_id = v_mat and pai_id is null and nome = q->>'a';
    insert into public.questoes (materia_id, texto_base_id, tipo, enunciado, imagens, dificuldade, anulada, hash)
    values (v_mat, p_texto, 'multipla_escolha', q->>'e',
      case when q ? 'i' then array[q->>'i'] else '{}'::text[] end,
      (q->>'d')::smallint, q->>'g' = '*',
      md5(lower(regexp_replace((q->>'e') || (q->'o')::text, '\s+', '', 'g'))))
    returning id into v_q;
    insert into public.alternativas (questao_id, letra, texto, correta)
    select v_q, chr(64 + o.i::int), o.t, chr(64 + o.i::int) = q->>'g'
    from jsonb_array_elements_text(q->'o') with ordinality o(t, i);
    insert into public.questao_assuntos values (v_q, v_ass, v_mat);
    insert into public.prova_questoes values (p_prova, v_q, (q->>'n')::smallint);
    n := n + 1;
  end loop;
  return n;
end $$;
revoke execute on function public.importar_questoes(bigint, text, jsonb, bigint) from public, anon, authenticated;
