# Ecos da Ampulheta

RPG de turno em pixel art de 16 bits, inspirado em **Chrono Trigger** e **Chrono Cross**, feito na **Godot 4.7**.

![Praça Maré Alta, com o Ren no centro](docs/imagens/praca_mare_alta.jpg)

> 🚧 **Em desenvolvimento.** O **Prólogo** já é jogável do começo ao fim: abertura no Farol, a Lara cercada por Encapuzados na Praça,
> o interior da Torre do Relógio e o chefe na Sala do Sino. A batalha em tela separada está sendo montada; colisões dos cenários externos ainda faltam.

---

## O mundo

A vila portuária **Maré Alta**, com sua torre do relógio em reforma, é o centro do mapa. A oeste fica a natureza (cachoeiras, a vila nas árvores, ruínas antigas), ao norte o poder (castelo e catedral) e a leste o perigo (a serra vulcânica).

![Mapa-múndi](docs/imagens/mapa_mundo.jpg)

### Cenários já jogáveis

| | | |
|---|---|---|
| Praça Maré Alta | Passagem pro Farol | Vale das Cachoeiras |
| Vila nas Árvores | Ruínas do Oeste | Campos do Moinho |
| Planalto Real | Serra Rachada | Cavernas de Lava |

![Os nove cenários](docs/imagens/cenarios.jpg)

Todos estão ligados entre si: estradas, píer, portões e cavernas levam de uma tela para outra, com transição de fade.
A estrada entre a Serra e os Moinhos começa **bloqueada por um deslizamento**, que some quando a história libera o caminho.

![Serra Rachada](docs/imagens/serra_rachada.jpg)

---

## Personagens

**Ren Altair**, o protagonista, já anda pelo mundo com animação de caminhada nas quatro direções.

![Ren andando](docs/imagens/ren_andando.gif)

**Lara Voss** espera na Praça Maré Alta. Converse com ela (tecla Z) e ela entra para a equipe, passando a seguir o Ren pelo mapa, como em Chrono Trigger.

![Lara andando](docs/imagens/lara_andando.gif)

![Diálogo com a Lara](docs/imagens/dialogo.jpg)

![Ficha do Ren Altair](docs/imagens/ren_altair.jpg)

---

## Sistema de batalha (em design)

A batalha já está toda planejada e é a próxima grande parte a ser programada. O design completo está em **[docs/mecanicas_de_batalha.md](docs/mecanicas_de_batalha.md)**.

- **Turnos com barra de tempo (ATB)**, no próprio cenário, como em Chrono Trigger. Inimigos são visíveis no mapa: atacar pelas costas dá Vantagem.
- **Barra de Areia:** o poder do Ren. Enche durante a luta e serve para **Adiantar** um aliado, **Atrasar** um inimigo, **Parar** o tempo ou **Rebobinar** o último golpe sofrido.
- **Campo de elementos**, como em Chrono Cross: cada ataque pinta o campo, e com 3 casas da mesma cor o personagem libera seu **Eco**.
- **Combos duplos e triplos**, liberados nas conversas da fogueira.
- 7 personagens com 8 técnicas cada, 9 estados, inimigos por era e os primeiros chefes (O Pêndulo e o Relojoeiro Cinzento).

![Roda de elementos](docs/imagens/roda_elementos.png)

---

## Como jogar

1. Baixe a [Godot 4.7](https://godotengine.org/download) (versão padrão, não a .NET).
2. Clone este repositório e abra a pasta no Godot (**Importar** > selecione `project.godot`).
3. Aperte **F5**.

| Ação | Teclado | Controle |
|---|---|---|
| Andar | Setas ou WASD | Direcional / analógico |
| Interagir | Z, Enter ou Espaço | A |
| Cancelar | X ou Esc | B |

---

## Como o projeto está organizado

```
assets/cenarios/      imagens de fundo dos cenários
assets/personagens/   sprites dos personagens
cenas/cenarios/       uma cena por cenário (fundo, colisões, saídas, pontos de chegada)
cenas/personagens/    o jogador
assets/retratos/      rostos usados na caixa de diálogo
scripts/              jogo.gd (controles, troca de tela, flags da história),
                      dialogo.gd (caixa de diálogo), npc.gd, seguidor.gd,
                      jogador.gd, cenario.gd, saida.gd, bloqueio.gd
```

Os cenários usam **fundos pré-renderizados**, como o próprio Chrono Cross: cada tela é uma imagem inteira, e as áreas de andar, as saídas e os obstáculos são desenhados por cima no Godot. Detalhes de como criar um cenário novo, desenhar colisões e fazer o personagem passar por trás de objetos estão no [LEIA-ME.md](LEIA-ME.md).

---

## Próximos passos

- [ ] Colisões em todos os cenários
- [ ] Camada da frente (o personagem passar por trás de torres, árvores e arcos)
- [ ] Interiores: Torre do Relógio, Farol, Castelo e Catedral
- [x] NPCs, caixa de diálogo com retratos e membro da equipe seguindo o jogador
- [x] Design do sistema de batalha ([mecânicas](docs/mecanicas_de_batalha.md))
- [ ] Programar o sistema de batalha por turnos
- [ ] Menu (equipe, itens, salvar)

---

*Artes de cenários e personagens geradas com auxílio de IA (Gemini e GPT) e ajustadas para o jogo.*
