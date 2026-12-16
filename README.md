<p align="center">
  <img src="docs/imagens/banner.jpg" alt="Ecos da Ampulheta: Ren, Iara, Tobias, Kiro e a equipe" width="100%">
</p>

<h1 align="center">Ecos da Ampulheta</h1>

<p align="center">
  RPG de turno em pixel art de 16 bits, inspirado em <b>Chrono Trigger</b> e <b>Chrono Cross</b>, feito na <b>Godot 4.7</b>.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Godot-4.7-478CBF?logo=godotengine&logoColor=white" alt="Godot 4.7">
  <img src="https://img.shields.io/badge/status-Ato%20I%20jog%C3%A1vel-f0b429" alt="Status: Ato I jogável">
  <img src="https://img.shields.io/badge/cen%C3%A1rios-30-2ea44f" alt="30 cenários">
  <img src="https://img.shields.io/badge/idioma-PT--BR-009c3b" alt="Português do Brasil">
</p>

<p align="center">
  <a href="#o-mundo">O mundo</a> ·
  <a href="#personagens">Personagens</a> ·
  <a href="#a-história-até-agora">História</a> ·
  <a href="#sistema-de-batalha">Batalha</a> ·
  <a href="#interface">Interface</a> ·
  <a href="#cutscenes-em-cg">Cutscenes</a> ·
  <a href="#como-jogar">Como jogar</a>
</p>

---

<p align="center">
  <img src="docs/imagens/abertura.gif" alt="Trecho da abertura em CG" width="480">
  <br><sub>Trecho da abertura em CG (42 s no jogo).</sub>
</p>

> 🚧 **Em desenvolvimento.** O **Prólogo** e o **Ato I inteiro** (Parte 1 e Parte 2) já são jogáveis do começo ao fim:
> o Ren e a Iara atravessam a Fenda, caem 300 anos no passado, ganham o **Sir Tobias**, enfrentam o Abade Morrow,
> são julgados em Vellmor, acordam o robô **Kiro** num futuro congelado e terminam o ato no **Cais Entre Horas**.
> O jogo tem abertura em vídeo, cutscenes em CG para os chefes, música própria, salvar e continuar,
> menu da equipe, lojas e forja, e **30 cenários** ligados entre si.

---

## O mundo

A vila portuária **Maré Alta**, com sua torre do relógio em reforma, é o centro do mapa. A oeste fica a natureza (cachoeiras, a vila nas árvores, ruínas antigas), ao norte o poder (castelo e catedral) e a leste o perigo (a serra vulcânica).

![Praça Maré Alta, com a Mercadora e o ferreiro](docs/imagens/praca_lojas.jpg)

![Mapa-múndi](docs/imagens/mapa_mundo.jpg)

### Cenários vivos

Os cenários usam **fundos pré-renderizados**, como o próprio Chrono Cross, mas não são imagens paradas: a água corre, as cachoeiras caem, o fogo pisca, as bandeiras balançam com o vento e o personagem passa **por trás** de colunas, arcos e postes.

<table>
  <tr>
    <td width="50%"><img src="docs/imagens/cenarios_vivos.gif" alt="Cachoeiras, praça e fogueira animadas"></td>
    <td width="50%"><img src="docs/imagens/agua_viva.gif" alt="Água correndo no mar e nos rios"></td>
  </tr>
  <tr>
    <td align="center"><sub>Cachoeiras, praça e acampamento</sub></td>
    <td align="center"><sub>Água viva no mar, no porto e nos rios</sub></td>
  </tr>
</table>

### Cenários já jogáveis

São **30 telas** em três épocas: o Presente, a **Era das Coroas** (300 anos atrás) e o **Futuro Parado** (ano 13.000).

| Presente | Era das Coroas | Futuro Parado e além |
|---|---|---|
| Praça Maré Alta | Maré-Alta fortificada | Maré-Alta congelada |
| Passagem pro Farol | Ponte de Brann | Porto congelado |
| Vale das Cachoeiras | Planalto da Catedral | Depósito |
| Vila nas Árvores | Nave dos pêndulos | Torre do relógio (11h59) |
| Ruínas do Oeste | Sala dos sinos e Cripta | Domo Abrigo |
| Campos do Moinho | Prisão de Vellmor | **Cais Entre Horas** |
| Planalto Real | Floresta dos Ninhos | |
| Serra Rachada e Cavernas de Lava | Ninho-Mãe | |
| Torre do Relógio (oficina e sinos) | | |
| Farol (térreo e lente) | | |
| Castelo e Catedral | | |

![Os nove cenários externos do Presente](docs/imagens/cenarios.jpg)

Todos estão ligados entre si: estradas, píer, portões e cavernas levam de uma tela para outra, com transição de fade.

---

## Personagens

Todos os personagens seguem o mesmo estilo **chibi** (cabeça grande, corpo pequeno), no mapa e na batalha, com caminhada de frente, de lado e de costas.

| | |
|---|---|
| ![Ren andando](docs/imagens/ren_andando.gif) | **Ren Altair** · Luz<br>O protagonista. Conserta relógios na torre de Maré Alta e viaja no tempo com o poder da **Areia**. |
| ![Iara andando](docs/imagens/lara_andando.gif) | **Iara Voss** · Fogo<br>Está cercada por Encapuzados na Praça Maré Alta. Depois da luta entra para a equipe e segue o Ren pelo mapa, como em Chrono Trigger. (No código ainda é `lara`.) |
| ![Sir Tobias andando](docs/imagens/tobias_andando.gif) | **Sir Tobias Brann** · Terra<br>Cavaleiro cuja alma vive presa numa armadura coberta de musgo. O tanque do grupo: **Golpe de Raiz**, **Juramento** (atrai os golpes para si), **Muralha de Musgo** e o Eco **Bosque Ancestral**. |
| ![Kiro andando](docs/imagens/kiro_andando.gif) | **Kiro** · Raio<br>Robô K-7 que dormia numa cápsula do Domo Abrigo, no Futuro Parado. Acorda quando o Ren dá corda nele com a chave. Tem a **Análise** (conta o truque de cada inimigo) e o Eco **Tempestade de Arquivo**. |
| ![Rainha Hoela andando](docs/imagens/hoela_andando.gif) | **Rainha Hoela** · Vento<br>Senhora do Ninho-Mãe e dos Vaerin. Primeiro chefe, depois aliada: entra como **4ª lutadora** contra o Abade no Ninho. |

![Diálogo com a Iara](docs/imagens/dialogo.jpg)

![Ficha do Ren Altair](docs/imagens/ren_altair.jpg)

---

## A história até agora

### Prólogo

Em Maré Alta, o Ren salva a Iara dos Encapuzados, sobe a Torre do Relógio e enfrenta a **Sentinela da Torre**. Uma Fenda se abre e leva os dois para longe do Presente.

### Ato I, Parte 1: Era das Coroas

A Fenda leva o Ren e a Iara **300 anos para trás**. Quatro das seis telas novas são versões antigas de lugares que o jogador já conhece.

| Tela | O que acontece |
|---|---|
| Maré-Alta fortificada | Chegada pela Fenda; a vila em guerra, com a torre do relógio ainda em andaimes |
| Ponte de Brann | Acampamento do exército (fogueira = salvar), batedores Vaerin, o Cavaleiro Oco e a entrada do **Sir Tobias** |
| Planalto da Catedral | Dois Encapuzados guardam a porta |
| Nave dos pêndulos | Quatro **pêndulos gigantes balançando**: passe no ritmo ou leve dano e volte |
| Sala dos sinos | Quebra-cabeça: toque os sinos na ordem certa (a pista está no vitral) |
| Cripta | Chefe em duas fases: o **Pêndulo Colossal** e depois o próprio **Abade Morrow** |

A Parte 1 termina de volta ao Presente, de noite, na **primeira cena de fogueira** (o jogador escolhe com quem conversar).

![Nave dos pêndulos](docs/imagens/ato1_nave.jpg)

### Ato I, Parte 2: o Julgamento, o Futuro Parado e o Ninho

| Cena | O que acontece |
|---|---|
| Julgamento em Vellmor | O Ren responde 3 perguntas, 3 testemunhas falam e 7 jurados votam. O Chanceler Dorn condena de qualquer jeito |
| Prisão de Vellmor | Fuga da cela com a chave de corda; a "armadura decorativa" da guarita é o Tobias. No gabinete, Dorn se revela da Ordem |
| Maré-Alta congelada | O **Futuro Parado**: chuva parada no ar, relógio em 11h59, e o Tobias vira estátua |
| Domo Abrigo | O Ren acorda o **Kiro** e o grupo enfrenta o **Guardião do Domo**. A gravação do Dia da Ampulheta |
| Volta às Coroas | Três semanas depois, na Ponte de Brann: o exército vai queimar a floresta ao nascer do sol |
| Floresta dos Ninhos | Escadas fechadas por cipós, alavancas e um elevador de cipó até os Vaerin |
| Ninho-Mãe | O segundo julgamento, a **Prova do Voo** contra a **Rainha Hoela**, e o Abade de volta com o Olho do Ninho |
| Cais Entre Horas | Uma doca fora do tempo. Fogueira com o Kiro, o Tobias e a Iara, e o fim do Ato I |

<table>
  <tr>
    <td width="50%"><img src="docs/imagens/p2_julgamento.jpg" alt="Julgamento em Vellmor"></td>
    <td width="50%"><img src="docs/imagens/p2_futuro.jpg" alt="Maré-Alta congelada no Futuro Parado"></td>
  </tr>
  <tr>
    <td align="center"><sub>Julgamento em Vellmor</sub></td>
    <td align="center"><sub>Maré-Alta congelada (Futuro Parado)</sub></td>
  </tr>
  <tr>
    <td><img src="docs/imagens/p2_porto.jpg" alt="Porto congelado"></td>
    <td><img src="docs/imagens/p2_floresta.jpg" alt="Floresta dos Ninhos"></td>
  </tr>
  <tr>
    <td align="center"><sub>Porto congelado</sub></td>
    <td align="center"><sub>Floresta dos Ninhos</sub></td>
  </tr>
  <tr>
    <td><img src="docs/imagens/p2_hoela_mapa.jpg" alt="A Rainha Hoela no Ninho-Mãe"></td>
    <td><img src="docs/imagens/p2_cais.jpg" alt="Fogueira no Cais Entre Horas"></td>
  </tr>
  <tr>
    <td align="center"><sub>Ninho-Mãe</sub></td>
    <td align="center"><sub>Fogueira no Cais Entre Horas</sub></td>
  </tr>
</table>

---

## Sistema de batalha

<p align="center">
  <img src="docs/imagens/batalha_guardiao.gif" alt="Luta contra o Guardião do Domo" width="640">
  <br><sub>Luta contra o Guardião do Domo, com o Kiro no grupo.</sub>
</p>

O design completo está em **[docs/mecanicas_de_batalha.md](docs/mecanicas_de_batalha.md)** (esse documento ainda descreve a versão antiga, com batalha no próprio mapa, e vai ser atualizado).

- **Tela separada, como em Chrono Cross:** encostar num inimigo no mapa abre a batalha. Heróis à direita, inimigos à esquerda e, ao fundo, o próprio cenário.
- **Turnos com barra de tempo (ATB, modo Espera)**, com a fila dos próximos turnos no topo e o menu Atacar / Técnica / Areia / Item / Defender / Fugir.
- **Barra de Areia:** o poder do Ren. Enche durante a luta e serve para **Adiantar** um aliado; **Atrasar** um inimigo é liberado ao vencer o Abade. **Parar** e **Rebobinar** vêm depois.
- **Campo de elementos**, como em Chrono Cross: cada ataque pinta o campo, e com 3 casas da mesma cor o personagem libera seu **Eco**.
- **Grupo de 3, como em Chrono Cross:** só o Ren e mais dois lutam. Quem já entrou para a equipe fica na **reserva** (ganha metade da experiência) e volta pela tela **Formação do Grupo**. A exceção é o Ninho-Mãe, onde a Rainha Hoela entra como 4ª.
- **Recarga das técnicas:** depois de usada, cada técnica espera alguns turnos do herói antes de voltar (⌛ no menu).
- **Cristais com raridade:** Comum ★ (3 PM), Raro ★★ (7 PM) e Épico ★★★ (13 PM). Quanto mais raro, mais dano, mais área, mais PM e mais recarga.
- **Chefes mais difíceis:** +40% de PV e +20% de dano, e **Fúria** abaixo de metade do PV (mais rápidos e mais fortes até o fim da luta).
- **Inimigos com truques próprios:** a Gaivota-Ladra rouba um item e foge, o Batedor Vaerin **recua** e só técnicas mágicas o alcançam, o Cavaleiro Oco tem armadura que o **Fogo derrete**, o Morcego-Pêndulo ataca **num ritmo**, a Gárgula de Vitral **racha** com 3 golpes físicos, o Guardião do Domo trava a mira e solta a **Varredura**.
- **Vitória** no estilo de Chrono Cross: XP, ouro, níveis, itens e **materiais** que os monstros deixam (penas, ossos, engrenagens…).
- **Planejado:** combos duplos e triplos (liberados nas conversas da fogueira), Vantagem e Emboscada, mais técnicas e estados.

<table>
  <tr>
    <td width="50%"><img src="docs/imagens/batalha_recarga.jpg" alt="Técnicas com recarga"></td>
    <td width="50%"><img src="docs/imagens/batalha_furia.jpg" alt="Chefe em Fúria"></td>
  </tr>
  <tr>
    <td align="center"><sub>Técnicas com cristais e recarga</sub></td>
    <td align="center"><sub>A Sentinela da Torre entra em Fúria</sub></td>
  </tr>
  <tr>
    <td><img src="docs/imagens/p2_hoela_batalha.jpg" alt="Prova do Voo contra a Rainha Hoela"></td>
    <td><img src="docs/imagens/batalha_hoela_4.jpg" alt="A Rainha Hoela lutando ao lado do grupo"></td>
  </tr>
  <tr>
    <td align="center"><sub>Prova do Voo contra a Rainha Hoela</sub></td>
    <td align="center"><sub>Hoela como 4ª lutadora contra o Abade</sub></td>
  </tr>
</table>

![Batalha com o Tobias](docs/imagens/ato1_batalha.jpg)

<p align="center"><img src="docs/imagens/roda_elementos.png" alt="Roda de elementos" width="420"></p>

---

## Interface

Toda a interface segue o estilo de Chrono Cross: painéis escuros com borda dourada, ouro e lugar atual sempre à vista e a arte de corpo inteiro de cada herói.

<table>
  <tr>
    <td width="50%"><img src="docs/imagens/ui_grupo.jpg" alt="Formação do Grupo"></td>
    <td width="50%"><img src="docs/imagens/ui_cristais.jpg" alt="Menu de cristais"></td>
  </tr>
  <tr>
    <td align="center"><sub><b>Formação do Grupo</b>: 3 vagas e a reserva</sub></td>
    <td align="center"><sub><b>Cristais</b>: encaixe as técnicas em cada herói</sub></td>
  </tr>
  <tr>
    <td><img src="docs/imagens/ui_loja.jpg" alt="Mercado da Praça"></td>
    <td><img src="docs/imagens/ui_forja.jpg" alt="Forja do Velho Brás"></td>
  </tr>
  <tr>
    <td align="center"><sub><b>Mercado da Praça</b> (Mercadora Dalva): comprar e vender</sub></td>
    <td align="center"><sub><b>Forja do Velho Brás</b>: equipamento com materiais e 3 cristais iguais viram 1 mais raro</sub></td>
  </tr>
</table>

O **menu da equipe** (I ou Tab) tem **Itens** (consumíveis e materiais), **Equipamento** (arma, armadura, capacete e acessório, com comparação de atributos), **Status** (técnicas aprendidas e as próximas), **Grupo**, **Itens-chave** e **Configurações**, além de ouro, tempo de jogo e lugar atual. Os números de itens, equipamentos e inimigos ficam em `scripts/batalha/dados_batalha.gd`.

---

## Cutscenes em CG

Cada chefe é apresentado com uma cutscene em CG antes da luta, com o nome e o título dele na tela.

<table>
  <tr>
    <td width="50%"><img src="docs/imagens/cg_pendulo.gif" alt="Pêndulo Colossal"></td>
    <td width="50%"><img src="docs/imagens/cg_abade.gif" alt="Abade Morrow"></td>
  </tr>
  <tr>
    <td align="center"><sub>Pêndulo Colossal</sub></td>
    <td align="center"><sub>Abade Morrow</sub></td>
  </tr>
  <tr>
    <td><img src="docs/imagens/cg_guardiao_domo.gif" alt="Guardião do Domo"></td>
    <td><img src="docs/imagens/cg_rainha_hoela.gif" alt="Rainha Hoela"></td>
  </tr>
  <tr>
    <td align="center"><sub>Guardião do Domo</sub></td>
    <td align="center"><sub>Rainha Hoela</sub></td>
  </tr>
</table>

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
| Menu da equipe (itens, equipamento, status, grupo) | I ou Tab | Y |
| Configurações (volume, brilho, tela cheia, teclas) | F1 | |

**Atalhos de teste (trapaças)**, que valem até fechar o jogo; um aviso no canto de cima mostra os ligados:

| Tecla | O que faz |
|---|---|
| F2 | Jogo 2x mais rápido |
| F3 | Os monstros do mapa não veem o Ren, e ele atravessa eles sem lutar |
| F4 | Os heróis não tomam dano; PM, Areia e itens não acabam |
| F5 | Menu de teste: pula para qualquer ponto da história |

O jogo abre com a **abertura em vídeo** (Z ou X pulam) e depois o título ("Aperte Z para começar").

---

## Como o projeto está organizado

```
assets/cenarios/      imagens de fundo dos cenários (e recortes da frente)
assets/personagens/   sprites dos heróis e NPCs (mapa e batalha)
assets/monstros/      sprites dos inimigos (mapa e batalha)
assets/retratos/      rostos usados na caixa de diálogo
assets/menu/          artes de corpo inteiro do menu da equipe
assets/efeitos/       efeitos visuais de golpes e magias
assets/audio/         músicas, ambiente e efeitos sonoros
assets/video/         abertura em CG e cutscenes dos chefes (chefes/)
assets/titulo/        logo e arte da tela de título
cenas/cenarios/       uma cena por cenário (fundo, colisões, saídas, pontos de chegada)
cenas/personagens/    o jogador e os NPCs
scripts/              jogo.gd (controles, troca de tela, flags, save, equipamento),
                      dialogo.gd, npc.gd, seguidor.gd, jogador.gd, cenario.gd,
                      saida.gd, bau.gd, fogueira.gd, tela_menu.gd, tela_config.gd,
                      abertura_cg.gd, evento_*.gd (cenas da história)
scripts/batalha/      batalha.gd (tela de batalha), combatente.gd,
                      dados_batalha.gd (todos os números, itens e equipamentos),
                      tela_vitoria.gd
docs/                 design da batalha e as imagens deste README
```

Detalhes de como criar um cenário novo, desenhar colisões e fazer o personagem passar por trás de objetos estão no [LEIA-ME.md](LEIA-ME.md).

---

## Próximos passos

- [x] Colisões em todos os cenários
- [x] Interiores: Torre do Relógio, Farol, Castelo e Catedral
- [x] NPCs, caixa de diálogo com retratos e membro da equipe seguindo o jogador
- [x] Sistema de batalha por turnos em tela separada
- [x] Prólogo jogável do começo ao fim
- [x] Tela de título, salvar e continuar
- [x] Menu da equipe (itens, equipamento, status, materiais)
- [x] Abertura em CG, música própria e configurações (F1)
- [x] Artes em estilo chibi no mapa e na batalha
- [x] Ato I, Parte 1: Era das Coroas
- [x] Ato I, Parte 2: o Julgamento, o Futuro Parado, a Floresta dos Ninhos e o Cais Entre Horas
- [x] Kiro e Rainha Hoela no grupo
- [x] Grupo de 3 com reserva, lojas, forja, cristais com raridade e recarga
- [x] Cutscenes em CG para os chefes
- [ ] Camada da frente em todos os cenários (o personagem passar por trás de torres, árvores e arcos)
- [ ] Arenas de batalha próprias para chefes e inimigos comuns
- [ ] Mais movimento nos cenários: árvores, folhas caindo, grama com vento
- [ ] Ato II

---

*Artes de cenários e personagens geradas com auxílio de IA (ChatGPT e Gemini) e ajustadas para o jogo; músicas geradas no Gemini; abertura e cutscenes animadas com Google Flow e Muse. Créditos completos em [CREDITOS.md](CREDITOS.md).*
