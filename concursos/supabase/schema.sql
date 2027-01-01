-- Banco de questões de concurso (PostgreSQL / Supabase)

-- ===== Classificação =====
create table bancas (
  id bigint generated always as identity primary key,
  nome text not null unique,
  sigla text unique
);
create table orgaos (
  id bigint generated always as identity primary key,
  nome text not null unique,
  sigla text
);
create table areas_atuacao (
  id bigint generated always as identity primary key,
  nome text not null unique            -- Fiscal, Policial, Tribunais...
);
create table cargos (
  id bigint generated always as identity primary key,
  nome text not null,
  area_id bigint references areas_atuacao,
  escolaridade text check (escolaridade in ('fundamental','medio','tecnico','superior')),
  unique nulls not distinct (nome, area_id, escolaridade)
);
create table materias (
  id bigint generated always as identity primary key,
  nome text not null unique
);
create table assuntos (
  id bigint generated always as identity primary key,
  materia_id bigint not null references materias,
  pai_id bigint,                       -- permite subassuntos
  nome text not null,
  unique (id, materia_id),
  unique nulls not distinct (materia_id, pai_id, nome),
  foreign key (pai_id, materia_id) references assuntos (id, materia_id)
);

-- ===== Provas e questões =====
create table provas (
  id bigint generated always as identity primary key,
  banca_id bigint not null references bancas,
  orgao_id bigint references orgaos,
  cargo_id bigint references cargos,
  ano smallint not null check (ano between 1980 and 2100),
  nome text not null,
  arquivo_prova text,                  -- caminho no Storage
  arquivo_gabarito text,
  unique nulls not distinct (banca_id, orgao_id, cargo_id, ano, nome)
);
create table textos_base (
  id bigint generated always as identity primary key,
  conteudo text not null
);
create table questoes (
  id bigint generated always as identity primary key,
  materia_id bigint not null references materias,
  texto_base_id bigint references textos_base,
  tipo text not null check (tipo in ('multipla_escolha','certo_errado')),
  enunciado text not null,
  imagens text[] not null default '{}',
  dificuldade smallint check (dificuldade between 1 and 5),
  anulada boolean not null default false,
  desatualizada boolean not null default false,
  explicacao text,
  status text not null default 'pendente' check (status in ('pendente','revisada')),
  hash text unique,                    -- evita cadastrar a mesma questão duas vezes
  criada_em timestamptz not null default now(),
  unique (id, materia_id)
);
create table alternativas (
  id bigint generated always as identity primary key,
  questao_id bigint not null references questoes on delete cascade,
  letra text not null,                 -- A..E, ou C/E
  texto text not null,
  correta boolean not null default false,
  unique (questao_id, letra),
  unique (id, questao_id)
);
create unique index uma_correta_por_questao on alternativas (questao_id) where correta;

create table prova_questoes (          -- a mesma questão pode cair em várias provas
  prova_id bigint not null references provas on delete cascade,
  questao_id bigint not null references questoes on delete cascade,
  numero smallint not null,
  primary key (prova_id, numero),
  unique (prova_id, questao_id)
);
create table questao_assuntos (
  questao_id bigint not null,
  assunto_id bigint not null,
  materia_id bigint not null,
  primary key (questao_id, assunto_id),
  foreign key (questao_id, materia_id) references questoes (id, materia_id) on delete cascade,
  foreign key (assunto_id, materia_id) references assuntos (id, materia_id)
);

-- ===== Seu histórico de estudo =====
create table respostas (
  id bigint generated always as identity primary key,
  usuario_id uuid not null default auth.uid() references auth.users on delete cascade,
  questao_id bigint not null references questoes on delete cascade,
  alternativa_id bigint not null,
  tempo_segundos int check (tempo_segundos >= 0),
  respondida_em timestamptz not null default now(),
  foreign key (alternativa_id, questao_id) references alternativas (id, questao_id) on delete cascade
);

create index on questoes (materia_id, dificuldade);
create index on questoes (texto_base_id);
create index on provas (banca_id, ano);
create index on prova_questoes (questao_id);
create index on questao_assuntos (assunto_id);
create index on respostas (usuario_id, questao_id);

-- ===== Segurança =====
-- Logados leem as questões; só o painel/chave service_role grava.
do $$
declare t text;
begin
  foreach t in array array['bancas','orgaos','areas_atuacao','cargos','materias','assuntos',
    'provas','textos_base','questoes','alternativas','prova_questoes','questao_assuntos']
  loop
    execute format('alter table %I enable row level security', t);
    execute format('create policy leitura on %I for select to authenticated using (true)', t);
  end loop;
end $$;

alter table respostas enable row level security;
create policy minhas_respostas on respostas for all to authenticated
  using (usuario_id = (select auth.uid())) with check (usuario_id = (select auth.uid()));

-- Questões que o usuário marcou com a bandeira (erro de texto, gabarito, classificação...)
create table sinalizacoes (
  usuario_id uuid not null default auth.uid() references auth.users on delete cascade,
  questao_id bigint not null references questoes on delete cascade,
  criada_em timestamptz not null default now(),
  primary key (usuario_id, questao_id)
);
create index on sinalizacoes (questao_id);
alter table sinalizacoes enable row level security;
create policy minhas_sinalizacoes on sinalizacoes for all to authenticated
  using (usuario_id = (select auth.uid())) with check (usuario_id = (select auth.uid()));

-- ===== Matérias iniciais =====
insert into materias (nome) values
  ('Língua Portuguesa'), ('Raciocínio Lógico Matemático'), ('Informática'),
  ('Direito Constitucional'), ('Direito Administrativo');
