# Banco de questões de concurso

`supabase/schema.sql` cria as tabelas. Rode uma vez num projeto Supabase novo (SQL Editor).

## Fluxo de cadastro de uma prova
1. Enviar o PDF da prova e o do gabarito definitivo.
2. A IA extrai questões e alternativas e classifica matéria, assunto e dificuldade.
3. As questões entram com `status = 'pendente'`.
4. Após conferência, passam para `revisada`.

Banca, ano, órgão e cargo vêm da prova; a área de atuação vem do cargo.
A dificuldade atribuída pela IA é uma estimativa (1 a 5).

## Formato
- Sublinhado no enunciado: `<u>...</u>`. Negrito: `<b>...</b>`.
- `[imagem]` marca a posição da figura; o arquivo fica em `imagens/` e o caminho em `questoes.imagens`.
- Juros, descontos, equivalência, séries de pagamentos e amortização entram na matéria `Matemática Financeira`; o resto em `Matemática`.
- Lotes são cadastrados com `supabase/importar_questoes.sql` (rodar depois do `schema.sql`).
  Questão repetida é recusada pelo `hash`; nesse caso, vincule a existente em `prova_questoes`.

## Site
`index.html` é o site inteiro (sem etapa de build): login, treino por matéria, revisão dos erros e desempenho.
Para testar: `python3 -m http.server` na raiz do repositório e abrir `/concursos/`.
Depois de publicar, coloque o endereço em Supabase > Authentication > URL Configuration
(Site URL e Redirect URLs), para os links de confirmação e de senha funcionarem.
As resoluções em `questoes.explicacao` foram escritas por IA e precisam de conferência.
