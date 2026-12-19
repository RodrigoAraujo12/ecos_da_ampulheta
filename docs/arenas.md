# Arenas de batalha (assets/arenas/)

O jogo já monta a arena sozinho a partir da foto do cenário. Para trocar por uma arte pintada,
salve um PNG 1280x720 nesta pasta com o nome do tema ou do chefe:

- Temas: campo.png, floresta.png, vila.png, interior.png, lava.png, futuro.png
- Chefes (têm prioridade): chefe_sentinela.png, chefe_pendulo.png, chefe_abade.png,
  chefe_abade_olho.png, chefe_guardiao_domo.png, chefe_rainha_hoela.png

As plataformas e o círculo do chefe continuam sendo desenhados por cima, então a arte NÃO deve ter plataformas.
O tema de cada cenário fica no Inspector do cenário (campo `arena`) ou na tabela TEMA_DA_CENA de arena_batalha.gd.

## Prompt (ChatGPT ou Gemini)
```
16-bit SNES JRPG battle background, pixel art, 1280x720, side view.
[DESCREVA A REGIÃO: ex. "green meadow with distant waterfalls and ruins"].
Horizon at 40% of the image height; the lower 60% is open flat ground with no objects,
no characters, no platforms, no text. Soft light, slightly hazy distance, same palette as the reference.
```
Anexe o cenário do mapa como referência de cores.
