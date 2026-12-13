# Ecos da Ampulheta

RPG de turno em pixel art de 16 bits, inspirado em **Chrono Trigger** e **Chrono Cross**, feito na **Godot 4.7**.

![Praça Maré Alta, com o Ren, a Iara e o Tobias](docs/imagens/praca_mare_alta.jpg)

> 🚧 **Em desenvolvimento.** O **Prólogo** e a **Parte 1 do Ato I (Era das Coroas)** já são jogáveis do começo ao fim:
> o Ren e a Iara atravessam a Fenda, caem 300 anos no passado, ganham o **Sir Tobias** como terceiro herói, atravessam a
> Catedral dos pêndulos e enfrentam o Abade Morrow. O jogo tem **abertura em vídeo**, tela de título, **música própria**,
> **salvar e continuar**, **menu da equipe** com itens e equipamento e **21 cenários** ligados entre si.

---

## O mundo

A vila portuária **Maré Alta**, com sua torre do relógio em reforma, é o centro do mapa. A oeste fica a natureza (cachoeiras, a vila nas árvores, ruínas antigas), ao norte o poder (castelo e catedral) e a leste o perigo (a serra vulcânica).

![Mapa-múndi](docs/imagens/mapa_mundo.jpg)

### Cenários já jogáveis

São **21 telas**: nove externas do Presente, os interiores e as seis telas da Era das Coroas (Ato I).

| | | |
|---|---|---|
| Praça Maré Alta | Passagem pro Farol | Vale das Cachoeiras |
| Vila nas Árvores | Ruínas do Oeste | Campos do Moinho |
| Planalto Real | Serra Rachada | Cavernas de Lava |
| Torre do Relógio (oficina e sinos) | Farol (térreo e lente) | Castelo (sala do trono) |
| Catedral (nave) | Maré-Alta fortificada | Ponte de Brann |
| Planalto da Catedral | Nave dos pêndulos | Sala dos sinos e Cripta |

![Os nove cenários externos](docs/imagens/cenarios.jpg)

Todos estão ligados entre si: estradas, píer, portões e cavernas levam de uma tela para outra, com transição de fade.
A estrada entre a Serra e os Moinhos começa **bloqueada por um deslizamento**, que some quando a história libera o caminho.

![Serra Rachada](docs/imagens/serra_rachada.jpg)

---

## Personagens

Todos os personagens seguem o mesmo estilo **chibi** (cabeça grande, corpo pequeno), no mapa e na batalha, com caminhada de frente, de lado e de costas.

**Ren Altair**, o protagonista, viaja no tempo com o poder da **Areia**.

![Ren andando](docs/imagens/ren_andando.gif)

**Iara Voss** (no código ainda `lara`) está cercada por Encapuzados na Praça Maré Alta. Depois da luta ela entra para a equipe e passa a seguir o Ren pelo mapa, como em Chrono Trigger.

![Iara andando](docs/imagens/lara_andando.gif)

![Diálogo com a Iara](docs/imagens/dialogo.jpg)

![Ficha do Ren Altair](docs/imagens/ren_altair.jpg)

**Sir Tobias Brann**, o cavaleiro cuja alma vive presa numa armadura coberta de musgo, entra na equipe na Ponte de Brann (Ato I). É o tanque do grupo: elemento Terra, muito PV e Defesa, técnicas **Golpe de Raiz**, **Juramento** (atrai os golpes para si) e **Muralha de Musgo**, e o Eco **Bosque Ancestral**. Mesmo chibi, ele é mais alto que o Ren e a Iara (118 px contra 100 no mapa).

Os inimigos do Ato I também ganharam versão chibi andando pelo mapa: o **Batedor Vaerin** (a coruja), o **Cavaleiro Oco**, os **Encapuzados** e o **Abade Morrow**.

![Sir Tobias andando](docs/imagens/tobias_andando.gif)

---

## Ato I, Parte 1: Era das Coroas

Ao fim do Prólogo a Fenda leva o Ren e a Iara **300 anos para trás**. Quatro das seis telas novas são versões antigas de lugares que o jogador já conhece.

| Tela | O que acontece |
|---|---|
| Maré-Alta fortificada | Chegada pela Fenda; a vila em guerra, com a torre do relógio ainda em andaimes |
| Ponte de Brann | Acampamento do exército (fogueira = salvar), batedores Vaerin, o Cavaleiro Oco e a entrada do **Sir Tobias** |
| Planalto da Catedral | Dois Encapuzados guardam a porta |
| Nave dos pêndulos | Quatro **pêndulos gigantes balançando**: passe no ritmo ou leve dano e volte; baú, Ocos, morcegos e o altar (salvar) |
| Sala dos sinos | Quebra-cabeça: toque os sinos na ordem certa (a pista está no vitral) |
| Cripta | Chefe em duas fases: o Pêndulo Colossal (com o Abade assistindo de longe) e depois o próprio Abade Morrow |

A Parte 1 termina de volta ao Presente, de noite, na **primeira cena de fogueira** (o jogador escolhe com quem conversar) e com o gancho para a Parte 2. O roteiro completo está no documento do Ato I, Parte 1.

![Nave dos pêndulos](docs/imagens/ato1_nave.jpg)

![Batalha com o Tobias](docs/imagens/ato1_batalha.jpg)

---

## Sistema de batalha

A batalha já funciona e é usada no Prólogo e no Ato I. O design completo está em **[docs/mecanicas_de_batalha.md](docs/mecanicas_de_batalha.md)** (esse documento ainda descreve a versão antiga, com batalha no próprio mapa, e vai ser atualizado).

- **Tela separada, como em Chrono Cross:** encostar num inimigo no mapa abre a batalha. Heróis à direita, inimigos à esquerda e, ao fundo, o próprio cenário escurecido.
- **Turnos com barra de tempo (ATB, modo Espera)**, com a fila dos próximos 5 turnos no topo e o menu Atacar / Técnica / Areia / Item / Defender / Fugir.
- **Barra de Areia:** o poder do Ren. Enche durante a luta e serve para **Adiantar** um aliado; **Atrasar** um inimigo é liberado ao vencer o Abade (Engrenagem Partida). **Parar** e **Rebobinar** vêm depois.
- **Campo de elementos**, como em Chrono Cross: cada ataque pinta o campo, e com 3 casas da mesma cor o personagem libera seu **Eco**.
- **Inimigos com truques próprios:** a Gaivota-Ladra rouba um item e foge, o Caranguejo-Relógio fecha a carapaça e a Sentinela da Torre (chefe do Prólogo) faz uma contagem que só para com 2 acertos.
  No Ato I: o Batedor Vaerin **recua** e só técnicas mágicas o alcançam, o Cavaleiro Oco tem armadura que o **Fogo derrete**, o Morcego-Pêndulo ataca **num ritmo** (dá para Defender na hora certa), a Gárgula de Vitral **racha** com 3 golpes físicos, e o chefe tem **duas fases**: o Pêndulo Colossal com a **Varredura** e o Abade Morrow com a **Hora Marcada**, que só se desfaz com Areia > Adiantar.
- **Reforço no meio da luta** (o Tobias entra no 3º turno na Ponte) e **segunda fase de chefe** são opções de `Jogo.batalha(...)`.
- **Vitória** com tela no estilo de Chrono Cross: XP, ouro, níveis, itens e **materiais** que os monstros deixam (penas, ossos, engrenagens…).
- **Equipamento:** arma, armadura, capacete e acessório para cada herói, com bônus de atributos. Todos os números ficam em `scripts/batalha/dados_batalha.gd`.
- **Grupo de 3, como em Chrono Cross:** só o Ren e mais dois lutam. Quem já entrou para a equipe fica na **reserva** e volta quando o jogador quiser, pela tela **Formação do Grupo** (menu da tecla I > Grupo). A reserva ganha metade da experiência. A exceção é a luta no Ninho-Mãe, onde a Rainha Hoela entra como 4ª.
- **Recarga das técnicas:** depois de usada, cada técnica espera alguns turnos do herói antes de voltar (⌛ no menu).
- **Cristais com raridade:** Comum ★ (3 PM), Raro ★★ (7 PM) e Épico ★★★ (13 PM). Quanto mais raro, mais dano, mais área, mais PM e mais recarga. Os raros caem dos chefes, custam caro na loja ou saem da forja: 3 cristais iguais viram 1 da raridade seguinte.
- **Lojas e ferreiros:** a Mercadora Dalva e o Velho Brás na Praça Maré Alta (depois da luta da Iara) e o Ferreiro da Maré-Alta das Coroas. Dá para comprar, vender e **forjar** equipamento com os materiais dos monstros.
- **Chefes mais difíceis:** +40% de PV e +20% de dano sobre a ficha, e **Fúria** abaixo de metade do PV (mais rápidos e mais fortes até o fim da luta). Os números ficam em `dados_batalha.gd` (`CHEFE_*`).
- **Música e sons:** trilha própria (gerada no Gemini) e efeitos para golpes, magias, portas e baús.
- **Planejado:** combos duplos e triplos (liberados nas conversas da fogueira), Vantagem e Emboscada, mais técnicas e estados.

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
| Menu da equipe (itens, equipamento, status) | I ou Tab | Y |
| Configurações (volume, brilho, tela cheia, teclas) | F1 | |

**Atalhos de teste (trapaças)**, que valem até fechar o jogo; um aviso no canto de cima mostra os ligados:

| Tecla | O que faz |
|---|---|
| F2 | Jogo 2x mais rápido |
| F3 | Os monstros do mapa não veem o Ren, e ele atravessa eles sem lutar |
| F4 | Os heróis não tomam dano; PM, Areia e itens não acabam |

O jogo abre com uma **abertura em vídeo** (CG de 42 s com o Ren, a Iara e o Encapuzado; Z ou X pulam), depois o título ("Aperte Z para começar").
Depois de cada vitória aparece a **tela de vitória**, no estilo de Chrono Cross: ouro, experiência,
o que cada herói subiu, os itens obtidos e a escolha de curar o grupo sem consumíveis, com Tônico e Éter, ou não curar.

O **menu da equipe** (I ou Tab), no estilo de Chrono Cross, mostra os três heróis com a arte de corpo inteiro e tem
**Itens** (consumíveis e materiais), **Equipamento** (com comparação de atributos), **Status** (técnicas aprendidas e as próximas),
**Itens-chave** e **Configurações**, além de ouro, tempo de jogo e lugar atual.

---

## Como o projeto está organizado

```
assets/cenarios/      imagens de fundo dos cenários
assets/personagens/   sprites dos heróis e NPCs (mapa e batalha)
assets/monstros/      sprites dos inimigos (mapa e batalha)
assets/retratos/      rostos usados na caixa de diálogo
assets/menu/          artes de corpo inteiro do menu da equipe
assets/efeitos/       efeitos visuais de golpes e magias
assets/audio/         músicas e efeitos sonoros (sfx/)
assets/video/         abertura em CG
assets/titulo/        logo e arte da tela de título
cenas/cenarios/       uma cena por cenário (fundo, colisões, saídas, pontos de chegada)
cenas/personagens/    o jogador
scripts/              jogo.gd (controles, troca de tela, flags, save, equipamento),
                      dialogo.gd, npc.gd, seguidor.gd, jogador.gd, cenario.gd,
                      saida.gd, bau.gd, fogueira.gd, tela_menu.gd, tela_config.gd,
                      abertura_cg.gd, evento_*.gd (cenas da história)
scripts/batalha/      batalha.gd (tela de batalha), combatente.gd,
                      dados_batalha.gd (todos os números, itens e equipamentos),
                      tela_vitoria.gd
```

Os cenários usam **fundos pré-renderizados**, como o próprio Chrono Cross: cada tela é uma imagem inteira, e as áreas de andar, as saídas e os obstáculos são desenhados por cima no Godot. Detalhes de como criar um cenário novo, desenhar colisões e fazer o personagem passar por trás de objetos estão no [LEIA-ME.md](LEIA-ME.md).

---

## Próximos passos

- [x] Colisões em todos os cenários
- [ ] Camada da frente (o personagem passar por trás de torres, árvores e arcos)
- [x] Interiores: Torre do Relógio (oficina e sala do sino), Farol (térreo e sala da lente), Castelo (sala do trono) e Catedral (nave)
- [x] NPCs, caixa de diálogo com retratos e membro da equipe seguindo o jogador
- [x] Design do sistema de batalha ([mecânicas](docs/mecanicas_de_batalha.md))
- [x] Sistema de batalha por turnos em tela separada
- [x] Prólogo jogável do começo ao fim
- [x] Sir Tobias no jogo (mapa, retrato, batalha, seguindo o grupo)
- [x] Tela de título, salvar e continuar
- [x] Menu da equipe (itens, equipamento, status, materiais)
- [x] Abertura em CG, música própria e configurações (F1)
- [x] Artes em estilo chibi no mapa e na batalha
- [x] Ato I, Parte 1: Era das Coroas (6 telas, Tobias, pêndulos, sinos, chefe em duas fases, fogueira)
- [ ] Polimento da Parte 1: efeitos sonoros novos, efeitos visuais maiores, poses de defesa e magia na batalha, retratos que faltam
- [ ] Ato I, Parte 2: o Julgamento, a Floresta dos Ninhos e o Futuro Parado

---

*Artes de cenários e personagens geradas com auxílio de IA (ChatGPT e Gemini) e ajustadas para o jogo; músicas geradas no Gemini; abertura animada com Google Flow e Muse.*
