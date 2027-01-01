-- Lições guiadas (rodar depois do schema.sql). Formato do conteúdo: ver LICOES.md

-- Recusa lição malformada. Devolve true ou interrompe dizendo o que está errado.
create function public.validar_blocos(p jsonb, so_perguntas boolean) returns boolean
language plpgsql immutable set search_path = '' as $$
declare b jsonb; tp text;
begin
  for b in select * from jsonb_array_elements(p) loop
    tp := b->>'tipo';
    if tp is null or tp not in ('texto','frase','passo','regra','dica','imagem','pergunta') then
      raise exception 'Tipo de bloco inválido: %', b;
    end if;
    if so_perguntas and tp <> 'pergunta' then raise exception 'O teste só aceita perguntas: %', b; end if;
    if tp = 'imagem' then
      if coalesce(b->>'src','') = '' or coalesce(b->>'alt','') = '' then raise exception 'Imagem precisa de src e alt: %', b; end if;
    elsif coalesce(b->>'t','') = '' then raise exception 'Bloco sem texto (t): %', b;
    end if;
    if tp = 'passo' and coalesce(b->>'titulo','') = '' then raise exception 'Passo sem título: %', b; end if;
    if tp = 'frase' and coalesce(b->>'trad','') = '' then raise exception 'Frase sem tradução (trad): %', b; end if;
    if tp = 'pergunta' then
      if jsonb_typeof(b->'o') is distinct from 'array' or jsonb_array_length(b->'o') not between 2 and 5 then
        raise exception 'Pergunta precisa de 2 a 5 alternativas: %', b;
      end if;
      if coalesce(b->>'c','') !~ '^[0-4]$' or (b->>'c')::int >= jsonb_array_length(b->'o') then
        raise exception 'Índice da correta (c) inválido: %', b;
      end if;
      if coalesce(b->>'ok','') = '' or coalesce(b->>'no','') = '' then raise exception 'Pergunta sem comentário (ok e no): %', b; end if;
      if b ? 'antes' then perform public.validar_blocos(b->'antes', false); end if;
    end if;
  end loop;
  return true;
end $$;

create function public.validar_licao(telas jsonb, teste jsonb) returns boolean
language plpgsql immutable set search_path = '' as $$
declare t jsonb;
begin
  if jsonb_typeof(telas) <> 'array' or jsonb_array_length(telas) = 0 then raise exception 'A lição precisa de telas'; end if;
  for t in select * from jsonb_array_elements(telas) loop
    if jsonb_typeof(t) <> 'array' or jsonb_array_length(t) = 0 then raise exception 'Tela vazia ou inválida'; end if;
    perform public.validar_blocos(t, false);
  end loop;
  if jsonb_typeof(teste) <> 'array' or jsonb_array_length(teste) <> 3 then raise exception 'O teste final precisa de 3 perguntas'; end if;
  return public.validar_blocos(teste, true);
end $$;

create table licoes (
  id bigint generated always as identity primary key,
  materia_id bigint not null references materias,
  assunto_id bigint,                   -- liga a lição às questões do mesmo assunto
  ordem int not null default 0,
  titulo text not null,
  resumo text not null,
  telas jsonb not null,
  teste jsonb not null,
  publicada boolean not null default false,
  criada_em timestamptz not null default now(),
  unique (materia_id, titulo),
  foreign key (assunto_id, materia_id) references assuntos (id, materia_id),
  constraint conteudo_valido check (validar_licao(telas, teste))
);
create table licoes_feitas (           -- uma linha por vez que a lição é concluída
  id bigint generated always as identity primary key,
  usuario_id uuid not null default auth.uid() references auth.users on delete cascade,
  licao_id bigint not null references licoes on delete cascade,
  acertos smallint not null check (acertos between 0 and 3),
  avaliacao smallint check (avaliacao between 1 and 4), -- Ruim, Regular, Ótima, Excelente
  feita_em timestamptz not null default now()
);
create table licoes_sinalizadas (
  usuario_id uuid not null default auth.uid() references auth.users on delete cascade,
  licao_id bigint not null references licoes on delete cascade,
  criada_em timestamptz not null default now(),
  primary key (usuario_id, licao_id)
);
create index on licoes (materia_id, ordem);
create index on licoes (assunto_id, materia_id);
create index on licoes_feitas (usuario_id, licao_id);
create index on licoes_feitas (licao_id);
create index on licoes_sinalizadas (licao_id);

alter table licoes enable row level security;
alter table licoes_feitas enable row level security;
alter table licoes_sinalizadas enable row level security;
create policy leitura on licoes for select to authenticated using (publicada);
create policy minhas_licoes on licoes_feitas for all to authenticated
  using (usuario_id = (select auth.uid())) with check (usuario_id = (select auth.uid()));
create policy minhas_licoes_sinalizadas on licoes_sinalizadas for all to authenticated
  using (usuario_id = (select auth.uid())) with check (usuario_id = (select auth.uid()));
