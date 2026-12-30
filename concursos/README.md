# Banco de questões de concurso

`supabase/schema.sql` cria as tabelas. Rode uma vez num projeto Supabase novo (SQL Editor).

## Fluxo de cadastro de uma prova
1. Enviar o PDF da prova e o do gabarito definitivo.
2. A IA extrai questões e alternativas e classifica matéria, assunto e dificuldade.
3. As questões entram com `status = 'pendente'`.
4. Após conferência, passam para `revisada`.

Banca, ano, órgão e cargo vêm da prova; a área de atuação vem do cargo.
A dificuldade atribuída pela IA é uma estimativa (1 a 5).
