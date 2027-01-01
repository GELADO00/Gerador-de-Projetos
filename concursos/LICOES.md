# Como escrever uma lição

Cada lição é uma linha da tabela `licoes` (`supabase/licoes.sql`). Só aparece no site com `publicada = true`.
O banco recusa lição fora do formato e diz o que corrigir.

| Campo | Uso |
|---|---|
| `materia_id` | Matéria da trilha |
| `assunto_id` | Opcional. Liga a lição às questões do assunto (botão "Treinar questões deste assunto") |
| `ordem` | Posição na trilha |
| `titulo`, `resumo` | Texto do cartão |
| `telas` | Lista de telas; cada tela é uma lista de blocos. "Continuar" revela um bloco por vez e, no fim da tela, limpa |
| `teste` | Exatamente 3 blocos `pergunta` |

## Blocos
```json
{"tipo":"texto","t":"Aceita **negrito**, *itálico* e <u>sublinhado</u>."}
{"tipo":"passo","titulo":"Leia tudo","t":"Explicação do passo."}
{"tipo":"regra","t":"O que precisa ser lembrado."}
{"tipo":"dica","t":"Um atalho."}
{"tipo":"imagem","src":"concursos/imagens/x.png","alt":"Descrição"}
{"tipo":"frase","t":"The shop is open.","trad":"A loja está aberta.","gloss":{"shop":"loja","open":"aberta"}}
{"tipo":"pergunta","t":"Quanto é 10% de 50?","o":["5","10","15"],"c":0,"ok":"Comentário do acerto","no":"Comentário do erro"}
```
- `passo`: a numeração é automática em cada tela.
- `frase`: `gloss` usa as palavras em minúsculas; só as listadas ficam tocáveis. `idioma` é opcional (padrão: Inglês).
- `pergunta`: de 2 a 5 alternativas; `c` é a posição da correta, começando em 0.
  `antes` (opcional) é uma lista de blocos mostrados acima da pergunta, por exemplo uma `frase`.

## Roteiro sugerido
Pergunta inicial → explicação curta → regra → passo a passo → dica → pergunta de prática → recapitulação → teste.
Errar na lição não conta no desempenho; concluir conta como dia de estudo.
