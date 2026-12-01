# Ecos da Ampulheta: base do projeto

## Testar
- Abra o projeto no Godot e aperte **F5** (ou o botão ▶). Começa na Praça Maré Alta.
- **Andar:** setas ou WASD (ou o direcional/analógico do controle).
- O mundo inteiro está ligado (veja o mapa de saídas abaixo). Ande até uma estrada, píer ou caverna para trocar de tela.
- Para ver as áreas invisíveis (saídas e colisões) enquanto joga: menu **Depurar > Formas de Colisão Visíveis**.

> Por enquanto não há colisões: o personagem anda por cima da água e das casas.
> A pasta `assets/cenarios/provisorio/` não é mais usada e pode ser apagada.

## Mapa de saídas
| Cenário | Saída | Leva a |
|---|---|---|
| Praça Maré Alta | Píer (direita) | Passagem pro Farol |
| Praça Maré Alta | Portão de madeira (embaixo) | Vale das Cachoeiras |
| Praça Maré Alta | Caminho de terra (canto superior esquerdo) | Campos do Moinho |
| Praça Maré Alta | Porta da Torre do Relógio | *(interior ainda não existe)* |
| Passagem pro Farol | Estrada no alto | Serra Rachada |
| Passagem pro Farol | Caverna com tochas | Cavernas de Lava |
| Passagem pro Farol | Porta do farol | *(interior ainda não existe)* |
| Vale das Cachoeiras | Trilha no alto à esquerda | Vila nas Árvores |
| Vale das Cachoeiras | Ruínas pequenas (borda esquerda) | Ruínas do Oeste |
| Campos do Moinho | Caminho no alto à esquerda | Planalto Real |
| Campos do Moinho | Estrada da direita | Serra Rachada (lado bloqueado) |
| Planalto Real | Portão do castelo / porta da catedral | *(interiores ainda não existem)* |
| Serra Rachada | Caverna | Cavernas de Lava |
| Serra Rachada | Estrada da esquerda | Campos do Moinho, **bloqueada** por pedras |
| Serra Rachada | Trilha no canto superior direito | *(região do fogo, futura)* |
| Cavernas de Lava | Túnel de baixo à esquerda / túnel da direita | Farol / Serra |

Saídas sem destino mostram "Ainda não há nada aqui." no rodapé da tela.

## Escala dos cenários
As imagens vieram em tamanhos diferentes. Cada **Fundo** tem uma escala que deixa a imagem com
2560 px de largura, para casas e personagem terem o mesmo tamanho em todas as telas.

## Bloqueios da história
O deslizamento na Serra Rachada é um nó `BloqueioMoinhos` (script `bloqueio.gd`). Ele some quando
`Jogo.flags["estrada_moinhos_livre"] = true`. Use o mesmo script para qualquer obstáculo que a história remova.

## Pastas
```
assets/cenarios/      imagens dos cenários (uma por cenário)
assets/personagens/   sprites (futuro)
cenas/cenarios/       uma cena .tscn por cenário
cenas/personagens/    jogador e, depois, NPCs e inimigos
scripts/              jogo.gd (autoload), jogador.gd, cenario.gd, saida.gd, bloqueio.gd
```

## Estrutura de um cenário
| Nó | Para quê |
|---|---|
| **Fundo** | A imagem do cenário (Sprite2D, sem centralizar, na posição 0,0) |
| **Colisoes** | Onde o jogador NÃO pode andar |
| **Mundo** | Jogador, NPCs e objetos. Tem Y-Sort: quem está mais abaixo na tela fica na frente |
| **Frente** | Recortes que ficam sempre na frente do jogador (topo da torre, copas de árvores) |
| **Saidas** | Áreas que levam a outro cenário |
| **Spawns** | Pontos de chegada (Marker2D). `inicio` é o padrão |

## Desenhar colisões
1. Selecione o nó **Colisoes** > clique com o botão direito > **Adicionar Nó Filho** > `CollisionPolygon2D`.
2. Clique ao redor do que deve bloquear (mar, casas, muros), ponto a ponto, e feche no primeiro ponto.
3. Use um polígono por bloco grande. Contorne a **base** das construções (onde encostam no chão), não o telhado.

## Fazer o personagem passar "atrás" de algo
1. No Krita/GIMP/Photopea, abra a imagem do cenário, apague tudo menos a parte que deve ficar na frente
   (por exemplo, a torre) e salve como **PNG com fundo transparente, do mesmo tamanho da imagem**.
2. No Godot, coloque esse PNG como `Sprite2D` dentro de **Frente**, com **Centered desligado** e posição 0,0.

## Criar um cenário novo
1. Coloque a imagem em `assets/cenarios/`.
2. Duplique uma cena de `cenas/cenarios/` (botão direito > Duplicar) e troque a textura do **Fundo**.
3. Mova as saídas e os spawns para os lugares certos e preencha `cena_destino` e `spawn_destino` no Inspetor.
4. Na cena de onde se chega, aponte a saída para o novo arquivo.

## Ajustes rápidos
- **Velocidade** do jogador: nó Jogador > Inspetor > `velocidade`.
- **Zoom** da câmera por cenário: nó raiz do cenário > `zoom_camera` (1 = normal, 1.5 = mais perto).
