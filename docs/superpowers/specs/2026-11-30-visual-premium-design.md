# Visual premium e épico (direção A: editorial cinematográfico)

## Intenção
A página funcionava, mas parecia estática e genérica (vidro fosco + esferas vermelhas, vermelho em tudo, sem transições).
Objetivo: parecer premium e épica, com acabamento de site de galeria, sem encher de animação.
Referência de motion e design engineering: https://github.com/emilkowalski/skills.

## Objetivos / não-objetivos / anti-objetivos
- Objetivo: identidade própria (estandarte de guerra à noite), hierarquia clara, retratos como protagonistas, movimento só com propósito.
- Não-objetivo: mudar lógica de counters, reconhecimento por print ou dados.
- Anti-objetivo: imitar a interface do jogo; animar o que se usa dezenas de vezes por guerra; pesar no celular.

## Abordagens consideradas
- A. Editorial cinematográfico (escolhida).
- B. Fantasia ornamentada: risco de kitsch e de parecer cópia da UI do jogo.
- C. Sala de guerra tática: premium técnico, menos "épico".

## Sistema
- Cores: noite #0D1220, superfície #141B2E, pergaminho #EDE5D3, ardósia #8B93A9, carmesim #D2304A (ação), ouro #D8B46A (melhor resultado / próximo passo), brasa #E8875A (alerta).
- Tipos: Cormorant Garamond (títulos, numerais grandes, sempre lining) + Figtree (interface, tabular-nums).
- Ousadia num lugar só: estado vazio do print vira abertura — título grande à esquerda, colunas de retratos do meta deslizando (linear, mascaradas) à direita.
- Resultados: entrada escalonada única quando a defesa muda; melhor dupla com chance combinada em numeral dourado.
- Barras de vitória (todas ~95%) viram medidor de confiança por batalhas (≥200, ≥50, <50).

## Motion
- ease-out `cubic-bezier(0.23,1,0.32,1)`, ease-in-out `cubic-bezier(0.77,0,0.175,1)`; nunca ease-in.
- Pressionar `scale(.97)` 160ms; hover só em `(hover:hover) and (pointer:fine)`.
- Diálogo 220ms entrada / 150ms saída via `@starting-style`; indicador de aba 260ms (transform).
- Retrato reconhecido entra 260ms; stagger de resultados 38ms (máx. 14 itens).
- Reduced motion: mosaico parado, só fades.
- `backdrop-filter` só no cabeçalho fixo e no diálogo.

## Restrições
- Arquivo único sem build; IDs do JS e `window.__e7` mantidos; nada de transform nos ancestrais do canvas.
