# Epic 7 GvG Meta

Fan app (GitHub Pages) para a Guerra de Guildas (GvG) de Epic Seven: o usuário manda o print da defesa inimiga e recebe os times de ataque que mais vencem. Responda ao usuário em português.

## Quando o usuário mandar um print da defesa inimiga

Esta é a função principal. Faça assim:

1. Olhe o print e identifique os heróis de cada time (uma torre de GvG tem 2 times de 3). Os nomes oficiais e os retratos estão em `data.js` (`E7_DATA.heroes`, chave = slug) e em `img/heroes/<slug>.png`. Se tiver dúvida entre dois heróis, abra os retratos com Read para comparar, ou use `tools\counter.ps1 -Find <parte do nome>`.
2. Rode a consulta (PowerShell):
   `powershell -ExecutionPolicy Bypass -File tools\counter.ps1 -Team1 "heroi a, heroi b, heroi c" -Team2 "..."`
   Use `-Missing "slug1,slug2"` com os heróis que o usuário disse não ter.
3. Responda com: os heróis reconhecidos (diga se algum ficou incerto), os 3 melhores counters de cada time com win rate e nº de batalhas, e a melhor dupla para a torre inteira sem repetir heróis. Poucas batalhas = menos confiável; diga isso.
4. Ofereça o link do app já preenchido: `https://marlonred.github.io/epic7-meta/?d=slug1,slug2,slug3&d2=slug4,slug5,slug6`.

## Dados

- `data.js` é gerado por `tools\scraper.ps1` a partir do E7GW (https://e7gw.xyz): batalhas reais das guildas do Top 50, defesas mais comuns e os 10 times de ataque mais usados contra cada uma.
- O GW Meta Tracker do Fribbels (fribbels.github.io/e7/gw-meta.html) foi descontinuado e sua API não responde mais; por isso a fonte é o E7GW.
- Atualizar e publicar: `tools\scraper.ps1` e depois `tools\publish.ps1`.
- Ver localmente: `tools\serve.ps1` (http://127.0.0.1:8090/). O reconhecimento por print no app só funciona via http, não abrindo o arquivo direto do disco.
