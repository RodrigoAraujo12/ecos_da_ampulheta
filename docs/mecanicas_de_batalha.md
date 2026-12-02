# Ecos da Ampulheta: mecânicas de batalha

> Documento de design do sistema de batalha (versão de 01/12/2026). Os números são o ponto de partida para testar e ajustar.

**Sumário:** [Visão geral](#visão-geral) · [Fluxo da batalha](#fluxo-da-batalha) · [Atributos e fórmulas](#atributos-e-fórmulas) · [Barra de Areia](#barra-de-areia) · [Elementos](#elementos-e-campo-de-elementos) · [Técnicas e combos](#técnicas-combos-e-posição) · [Estados e itens](#estados-defesa-e-itens) · [Progressão](#progressão) · [Inimigos e chefes](#inimigos-e-chefes-de-exemplo) · [Como montar no Godot](#como-montar-no-godot)

## Visão geral

A batalha é por turnos com barra de tempo (ATB), acontece no próprio cenário sem tela separada e gira em torno de um recurso de grupo, a Barra de Areia, que manipula a ordem dos turnos.

Quatro pilares guiam todas as regras:

- **O tempo é a arma.** Quem age primeiro importa mais que quem bate mais forte. A Barra de Areia deixa o jogador mexer nessa ordem.
- **O grupo luta junto.** Técnicas duplas e triplas valem mais que a soma dos ataques sozinhos, e são liberadas nas fogueiras.
- **O campo lembra.** Cada ataque pinta o campo com um elemento, como em Chrono Cross; repetir um elemento o fortalece.
- **Tudo é visível.** Inimigos aparecem no mapa, sem encontros aleatórios; a ordem dos próximos turnos aparece na tela.

Grupo em batalha: **3 personagens** (como em Chrono Trigger), escolhidos entre os seis jogáveis e o Cinzento opcional. Ren é obrigatório, exceto no Ato II.

## Fluxo da batalha

Uma batalha começa quando o Ren encosta num inimigo do mapa e termina em vitória, derrota ou fuga; no meio, cada combatente age quando sua barra de tempo enche.

**Início do encontro**

| Como começou | O que acontece |
| --- | --- |
| Encontro normal (encostar de frente) | Todas as barras começam com um valor aleatório entre 0 e 30% |
| **Vantagem** (atacar o inimigo pelas costas com Z) | Barras do grupo começam em 60%; as dos inimigos em 0 |
| **Emboscada** (o inimigo toca o Ren pelas costas) | O contrário: inimigos em 60%, grupo em 0, e o grupo não pode fugir no primeiro turno |
| Batalha de história ou chefe | Barras em 0; posições definidas na cena |

Na transição, a música muda e os personagens correm até posições de batalha **no próprio cenário**, como em Chrono Trigger. Cada encontro tem um arquivo com as posições dos inimigos e do grupo.

**Os turnos**

Cada combatente tem uma barra de 0 a 100 que enche sozinha conforme a Velocidade. Ao chegar a 100, ele age e a barra volta a 0. Os inimigos agem sozinhos; para o grupo, abre o menu.

Há dois modos, escolhidos nas opções: **Espera** (o tempo para enquanto o menu está aberto, padrão) e **Ativo** (o tempo não para, como no modo Ativo de Chrono Trigger). No topo da tela, uma fila mostra os próximos 6 turnos previstos, o que faz a Barra de Areia ser fácil de entender.

**Comandos do menu**

| Comando | O que faz |
| --- | --- |
| Atacar | Golpe físico com a arma; pinta o campo com o elemento do personagem |
| Técnica | Habilidade que gasta PM (pontos de magia) |
| Combo | Técnica dupla ou tripla; só aparece quando os parceiros envolvidos também estão com a barra cheia |
| Areia | Gasta a Barra de Areia: Atrasar, Adiantar ou Parar |
| Item | Usa um item do inventário |
| Defender | Reduz o dano recebido pela metade até o próximo turno e guarda 30% da barra de tempo |
| Fugir | Tenta escapar; não funciona contra chefes |

**Fim da batalha**

- **Vitória:** todos os inimigos derrotados. O grupo ganha experiência, ouro, Pontos de Técnica e, às vezes, itens. Personagens derrotados ficam com 1 PV.
- **Derrota:** os três do grupo derrotados. Tela de fim de jogo e volta ao último save. Na batalha final, a derrota leva ao Final Ruim.
- **Fuga:** chance de 50%, mais 5% para cada ponto de Velocidade média do grupo acima da dos inimigos (máximo 90%). Falhar gasta o turno de quem tentou.

## Atributos e fórmulas

Oito atributos e quatro fórmulas bastam para todo o combate.

**Atributos**

| Atributo | Para que serve |
| --- | --- |
| PV | Pontos de vida; em 0, o personagem cai |
| PM | Pontos de magia, gastos por técnicas |
| Força | Dano de Atacar e de técnicas físicas |
| Magia | Dano e cura de técnicas mágicas |
| Defesa | Reduz dano físico |
| Resistência | Reduz dano mágico e chance de sofrer estados |
| Velocidade (1 a 16) | Quão rápido a barra de tempo enche |
| Sorte | Chance de crítico e de itens raros |

**Valores no nível 1**

| Personagem | Papel | PV | PM | For | Mag | Def | Res | Vel | Sorte |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Ren Altair | Equilibrado | 80 | 12 | 10 | 8 | 8 | 7 | 12 | 8 |
| Lara Voss | Dano em área | 70 | 16 | 7 | 12 | 6 | 9 | 10 | 7 |
| Sir Tobias Brann | Tanque | 120 | 6 | 12 | 4 | 14 | 8 | 6 | 5 |
| Nyx de Lumen | Cura e controle | 60 | 22 | 4 | 14 | 5 | 12 | 11 | 9 |
| K-7 "Kiro" | Suporte | 90 | 14 | 9 | 9 | 10 | 10 | 8 | 6 |
| Maru | Dano físico rápido | 85 | 8 | 14 | 5 | 7 | 5 | 15 | 10 |

O Relojoeiro Cinzento entra já no nível do grupo, com Magia muito alta e PV baixo.

**Barra de tempo** (pontos por segundo; com Velocidade 12, um turno a cada 2,3 segundos)

```math
\text{ganho} = (\text{Velocidade} + 10) \times 2
```

**Dano físico** (Ataque = Força + poder da arma)

```math
\text{dano} = \text{Ataque} \times 2 \times \frac{100}{100 + \text{Defesa}} \times \text{variação} \times \text{elemento} \times \text{campo} \times \text{crítico}
```

**Dano ou cura mágica**

```math
\text{dano} = \text{Poder} \times \left(1 + \frac{\text{Magia}}{20}\right) \times \frac{100}{100 + \text{Resistência}} \times \text{variação} \times \text{elemento} \times \text{campo}
```

Na cura, a parte da Resistência sai da conta.

**Multiplicadores**

- Variação: sorteio entre 0,9 e 1,1, para o dano não ser sempre igual.
- Elemento: ×1,5 contra fraqueza, ×0,5 contra resistência, ×1 no resto. Alguns chefes absorvem um elemento e se curam.
- Campo: de ×1 a ×1,3 (ver Campo de elementos).
- Crítico: só físico, chance de Sorte ÷ 4 %, dano ×1,5.
- Acerto físico: Precisão da arma menos Evasão do alvo, entre 10% e 100%. Técnicas mágicas sempre acertam.
- Dano mínimo: 1.

## Barra de Areia

A Barra de Areia guarda até 3 cargas, enche durante a luta e é gasta para mexer na fila de turnos; ela é o poder que a Semente deixou no Ren, por isso só existe com ele no grupo.

**Como enche** (cada carga = 100 pontos; a barra vai de 0 a 300)

| Evento | Pontos |
| --- | --- |
| Qualquer ataque ou técnica do grupo que acerta | +8 |
| Acertar a fraqueza de um inimigo | +15 a mais |
| Golpe crítico | +10 a mais |
| Um aliado perde vida | +1 para cada 2% do PV máximo dele |
| Batalha começa com Vantagem | começa com 1 carga |

A barra zera ao fim de cada batalha, para o jogador gastar em vez de guardar.

**Como gasta**

Usar Areia é uma ação livre: abre no menu de qualquer aliado sem gastar o turno dele, no máximo uma vez por turno.

| Poder | Custo | Efeito | Quando é liberado |
| --- | --- | --- | --- |
| **Adiantar** | 1 carga | Barra de tempo de um aliado +50; se passar de 100, ele age logo em seguida | Prólogo |
| **Atrasar** | 1 carga | Barra de tempo de um inimigo −50 | Ato I |
| **Parar** | 3 cargas | Todos os inimigos congelam até cada aliado agir uma vez | Fim do Ato I |
| **Rebobinar** | 3 cargas, uma vez por batalha | Desfaz a última ação de um inimigo: o grupo recupera o PV perdido e os estados somem | Ato III, depois que o Ren volta |

**Regras de equilíbrio**

- Chefes resistem: Atrasar tira só 25 da barra deles, e Parar dura metade (até dois aliados agirem).
- Alguns inimigos do Futuro Parado e o Relojoeiro Cinzento **roubam Areia**: um golpe deles tira 1 carga do grupo.
- **No Ato II, sem o Ren, a barra some da tela.** O jogador sente a falta dele na luta, como a história pede. Quando ele volta, ganha Rebobinar de presente.
- A fila de turnos no topo mostra a mudança na hora: ao escolher Atrasar, o ícone do inimigo desliza para trás antes de confirmar.

## Elementos e campo de elementos

Cada personagem tem um elemento, cada elemento vence o próximo da roda, e o campo guarda as três últimas cores usadas para fortalecer quem repete o elemento.

![Roda de elementos](imagens/roda_elementos.png)

Luz e Sombra ficam fora da roda: são fortes uma contra a outra e neutras contra o resto. Por isso o Ren e o Cinzento sempre se machucam muito quando lutam.

**O campo**

No canto da tela ficam 3 casas coloridas, como em Chrono Cross. Toda ação com elemento (Atacar, Técnica, Combo, inclusive dos inimigos) entra pela esquerda e empurra a casa mais antiga para fora. Itens e Areia não pintam o campo.

| Situação no campo | Efeito na próxima ação daquele elemento |
| --- | --- |
| Cada casa da mesma cor | +10% de dano ou cura (até +30%) |
| Cada casa do elemento que vence o seu | −10% |
| As 3 casas da mesma cor | Libera o **Eco** daquele elemento |

**Ecos**

Com o campo todo de uma cor, o personagem daquele elemento pode usar seu Eco: a técnica mais forte dele, que custa 0 PM e limpa o campo.

| Personagem | Eco | Efeito |
| --- | --- | --- |
| Ren | Meio-dia Eterno | Dano de Luz em todos os inimigos e +1 carga de Areia |
| Lara | Fornalha | Dano de Fogo em todos e Queimadura |
| Brann | Muralha Antiga | O grupo recebe metade do dano por 3 turnos |
| Nyx | Maré do Sino | Cura todo o grupo e remove estados |
| Kiro | Sobrecarga | Dano de Raio em um inimigo e Atordoa |
| Maru | Revoada | 5 golpes de Vento em alvos aleatórios |
| Cinzento | Hora Morta | Dano de Sombra em todos e Atrasa todos −30 |

Os inimigos também pintam o campo. Um chefe de Fogo que ataca três vezes seguidas pode tomar o campo e usar o Eco dele, o que dá um motivo para cortar a sequência com Atrasar.

## Técnicas, combos e posição

Cada personagem aprende 8 técnicas com Pontos de Técnica ganhos nas lutas; combos duplos e triplos vêm das conversas na fogueira e usam os turnos de todos os envolvidos.

**Área de efeito**

Como a luta acontece no cenário, a posição dos inimigos importa, igual a Chrono Trigger. Os inimigos às vezes andam durante a luta, então a mesma técnica pode pegar 1 ou 3 alvos.

| Área | Quem atinge |
| --- | --- |
| Alvo único | Só o escolhido |
| Linha | Todos numa reta entre o atacante e o alvo |
| Círculo | O alvo e quem estiver a até 48 px dele |
| Todos | Todos os inimigos |

**As 8 técnicas de cada um** (na ordem em que são aprendidas)

| Personagem | Técnica | PM | Área | Efeito |
| --- | --- | --- | --- | --- |
| Ren | Corte de Corda | 2 | Alvo único | Dano físico de Luz e Atrasa o alvo −15 |
| Ren | Clarão | 4 | Círculo | Dano de Luz e chance de Cegueira |
| Ren | Dar Corda | 3 | Um aliado | Rápido por 3 turnos |
| Ren | Engrenagem Giratória | 6 | Linha | 3 golpes físicos de Luz |
| Ren | Ponteiro Certeiro | 5 | Alvo único | Golpe físico com crítico garantido |
| Ren | Hora Cheia | 10 | Todos | Dano de Luz |
| Ren | Segundo Extra | 8 | Ele mesmo | A barra de tempo enche na hora: age de novo em seguida |
| Ren | Relógio de Sol | 16 | Todos | Dano forte de Luz e cura o grupo em 20% |
| Lara | Arpão em Chamas | 3 | Linha | Dano de Fogo |
| Lara | Granada de Vapor | 5 | Círculo | Dano de Fogo e Queimadura |
| Lara | Puxão | 2 | Alvo único | Puxa o inimigo para perto dela e Atrasa −20 (muda a posição para as técnicas em linha e círculo) |
| Lara | Caldeira | 6 | Todos | Dano de Fogo |
| Lara | Corrente Quente | 4 | Alvo único | Dano de Fogo e rouba PM |
| Lara | Pistão | 7 | Linha | Golpe físico que ignora metade da Defesa |
| Lara | Válvula de Escape | 8 | Círculo | Dano forte de Fogo; a Lara perde 10% do PV |
| Lara | Locomotiva | 16 | Linha | Dano enorme de Fogo em todos no caminho |
| Brann | Provocar | 1 | Todos | Inimigos atacam o Brann por 2 turnos |
| Brann | Raiz Firme | 3 | Ele mesmo | Defesa +50% por 3 turnos |
| Brann | Golpe de Escudo | 3 | Alvo único | Dano físico e Atordoar |
| Brann | Juramento | 5 | Todos os aliados | Defesa +25% por 3 turnos |
| Brann | Corte Sísmico | 6 | Linha | Dano físico de Terra |
| Brann | Musgo Antigo | 5 | Ele mesmo | Recupera 10% do PV por turno, durante 3 turnos |
| Brann | Queda do Montante | 9 | Círculo | Dano forte de Terra |
| Brann | Último Bastião | 14 | Ele mesmo | Fica com 1 PV em vez de cair (uma vez por batalha) e Provoca |
| Nyx | Badalada | 3 | Um aliado | Cura média |
| Nyx | Sino Calmo | 4 | Alvo único | Sono |
| Nyx | Gota | 3 | Alvo único | Dano de Água e Molhado |
| Nyx | Repique | 6 | Todos os aliados | Cura pequena |
| Nyx | Sino de Despertar | 8 | Um aliado | Revive com 50% do PV |
| Nyx | Maré Alta | 8 | Todos | Dano de Água e Molhado |
| Nyx | Sino Grave | 8 | Todos | Lento em todos os inimigos |
| Nyx | Voz da Semente | 18 | Alvo único | Cancela a próxima ação do inimigo: a barra dele volta a 0, inclusive em chefes |
| Kiro | Escanear | 1 | Alvo único | Mostra PV, fraquezas e próximo ataque do inimigo |
| Kiro | Pulso | 4 | Linha | Dano de Raio e Atordoar |
| Kiro | Overclock | 4 | Um aliado | Rápido por 3 turnos |
| Kiro | Campo de Força | 6 | Todos os aliados | Resistência +30% por 3 turnos |
| Kiro | Canhão de Raio | 7 | Alvo único | Dano forte de Raio |
| Kiro | Reparo | 5 | Um aliado | Cura média |
| Kiro | Barragem | 10 | Todos | 4 tiros de Raio em alvos aleatórios |
| Kiro | Protocolo Final | 16 | Todos | Dano enorme de Raio; o Kiro fica Lento por 3 turnos |
| Maru | Golpe Duplo | 2 | Alvo único | Dois golpes físicos de Vento |
| Maru | Chamar o Lince | 4 | Alvo único | O lince ataca e o próximo turno da Maru vem mais cedo (+30) |
| Maru | Rasteira | 3 | Alvo único | Golpe físico e Atrasa −25 |
| Maru | Rugido da Tribo | 5 | Ela mesma | Força +30% por 3 turnos |
| Maru | Vendaval | 6 | Linha | Dano de Vento |
| Maru | Garras Gêmeas | 7 | Alvo único | Maru e o lince atacam juntos: 4 golpes |
| Maru | Folha ao Vento | 6 | Ela mesma | Desvia de todo golpe físico por 2 turnos |
| Maru | Caçada | 14 | Alvo único | Golpes seguidos até o alvo cair, no máximo 6 |
| Cinzento | Ponteiro Negro | 4 | Alvo único | Dano de Sombra |
| Cinzento | Ferrugem | 5 | Alvo único | Defesa do inimigo −30% por 3 turnos |
| Cinzento | Ampulheta Invertida | 6 | Alvo único | Lento |
| Cinzento | Roubar Hora | 6 | Alvo único | Tira 30 da barra do inimigo e passa para a dele |
| Cinzento | Foice do Tempo | 9 | Linha | Dano forte de Sombra |
| Cinzento | Eclipse | 10 | Todos | Dano de Sombra |
| Cinzento | Envelhecer | 12 | Alvo único | Tira 25% do PV atual do inimigo (não funciona em chefes) |
| Cinzento | Meia-Noite | 20 | Todos | Dano enorme de Sombra; gasta 1 carga de Areia |

O Cinzento já entra no grupo sabendo as 8, porque chega tarde na história.

**Combos duplos**

Aparecem no comando Combo quando os dois estão com a barra cheia. Os dois gastam o turno e o PM somado. Um combo pinta duas casas do campo, uma com cada elemento. Cada dupla é liberada numa conversa específica na fogueira.

| Dupla | Combo | Área | Efeito |
| --- | --- | --- | --- |
| Ren + Lara | Engrenagem Solar | Linha | Dano de Luz e Fogo |
| Ren + Nyx | Sino do Amanhecer | Todos os aliados | Cura e revive quem caiu |
| Ren + Brann | Escudo do Ponteiro | Um aliado | O Brann recebe todo o dano dirigido a ele por 3 turnos |
| Lara + Kiro | Arpão Elétrico | Linha | Dano de Fogo e Raio, Atordoar |
| Nyx + Kiro | Chuva Condutora | Todos | Dano de Água e Raio; dobra contra inimigos molhados |
| Brann + Maru | Avalanche | Círculo | Dano de Terra e Vento |
| Maru + Nyx | Tufão de Maré | Todos | Dano de Vento e Água e Atrasa todos −20 |

**Combos triplos**

Precisam dos três com a barra cheia e de uma **Pedra de Eco**, item ganho numa cena de fogueira com o trio. São os golpes mais fortes do jogo.

| Trio | Combo | Efeito |
| --- | --- | --- |
| Ren + Lara + Kiro | Clepsidra | Dano enorme em todos e enche 1 carga de Areia |
| Brann + Nyx + Maru | Raízes do Mundo | Dano de Terra em todos e o grupo se cura 30% |
| Ren + Nyx + Cinzento | Ampulheta Partida | Combo secreto: zera as barras de tempo de todos os inimigos |

## Estados, defesa e itens

Nove estados cobrem o jogo todo; quase todos duram poucos turnos e mexem na barra de tempo, para combinar com o tema.

**Estados**

| Estado | Efeito | Duração | Quem causa |
| --- | --- | --- | --- |
| Veneno | Perde 5% do PV a cada turno | Até curar | Feras da Era das Raízes |
| Queimadura | Perde 8% do PV a cada turno, Defesa −20% | 3 turnos | Fogo (Lara) |
| Molhado | Recebe dano de Raio em dobro, Fogo pela metade | 3 turnos | Água (Nyx) |
| Sono | Não age; acorda ao receber dano | 3 turnos | Nyx, corujas das Coroas |
| Atordoado | Barra de tempo volta a 0 | Instantâneo | Raio (Kiro) |
| Cegueira | Acerto físico −50% | 3 turnos | Luz (Ren) |
| Lento | Barra enche na metade da velocidade | 3 turnos | Inimigos e Areia de chefes |
| Rápido | Barra enche 1,5 vez mais rápido | 3 turnos | Kiro, itens |
| Desfasado | Some da luta: não age e não pode ser atingido | 2 turnos | Robôs do Futuro Parado |

Resistência alta reduz a chance de sofrer estados. Chefes são imunes a Sono e Desfasado.

**Defender**

Defender corta o dano recebido pela metade até o próximo turno e deixa a barra de tempo em 30% em vez de 0. O Brann, ao Defender, também protege quem estiver a até 48 px dele.

**Itens de batalha**

No máximo 10 de cada item no inventário. Usar item não pinta o campo.

| Item | Efeito | Preço |
| --- | --- | --- |
| Tônico | Cura 60 PV | 20 |
| Tônico Forte | Cura 250 PV | 120 |
| Éter | Recupera 20 PM | 150 |
| Grão Dourado | Revive com 30% do PV | 200 |
| Antídoto | Remove Veneno | 10 |
| Sal de Maré | Remove todos os estados | 80 |
| Ampola de Areia | +1 carga de Areia (só com o Ren no grupo) | Não vende; só achada em baús |

## Progressão

O grupo sobe até o nível 60 com experiência, aprende técnicas com Pontos de Técnica e usa 4 peças de equipamento, como em Chrono Trigger.

**Níveis**

```math
\text{XP para o próximo nível} = 20 \times \text{nível}^2
```

- Do nível 1 para o 2: 20 XP. Do 29 para o 30: 16.820 XP.
- Quem está fora da luta ganha 75% da experiência, para o jogador poder trocar o grupo sem treinar ninguém do zero.
- A cada nível, cada atributo cresce num ritmo próprio do personagem: o Brann ganha muito PV e Defesa, a Nyx ganha muita Magia e PM, a Maru ganha muita Força e Velocidade.
- Velocidade cresce devagar (no máximo 16), porque mexe direto na ordem dos turnos.

**Pontos de Técnica**

Cada inimigo dá de 1 a 5 Pontos de Técnica. Cada técnica nova custa mais: a 1ª custa 5, a 8ª custa 300. As técnicas são aprendidas em ordem fixa, como em Chrono Trigger.

**Equipamento**

| Peça | O que muda | Exemplo |
| --- | --- | --- |
| Arma | Poder de ataque, Precisão, às vezes um elemento | Chave de Corda (Ren): +8 de ataque |
| Armadura | Defesa e Resistência | Colete de Oficina: +6 Defesa |
| Capacete | Defesa e Resistência a estados | Óculos de Aviador: imune a Cegueira |
| Acessório | Um efeito especial | Pingente de Areia: a barra de Areia enche 25% mais rápido |

Cada personagem só usa as armas do seu tipo (espada, arpão, montante, pingente-sino, braços-canhão, punhos, foice).

## Inimigos e chefes de exemplo

Cada era tem inimigos com um elemento e um truque próprio; os chefes ensinam uma mecânica por vez, começando pela Barra de Areia.

**Inimigos comuns** (a fraqueza é sempre o elemento que vence o deles na roda)

| Era | Inimigo | Elemento | Fraco a | Truque |
| --- | --- | --- | --- | --- |
| Presente | Caranguejo-Engrenagem | Água | Raio | Fecha a carapaça: Defesa ×3 até levar um golpe de Raio |
| Presente | Gaivota Rabugenta | Vento | Fogo | Rouba um Tônico e foge se não for derrotada em 3 turnos |
| Era das Raízes | Javali de Musgo | Terra | Vento | Investe em linha e atinge quem estiver no caminho |
| Era das Raízes | Flor-Boca | Água | Raio | Causa Veneno; não anda |
| Lumen | Constructo de Vidro | Raio | Terra | Reflete a primeira técnica mágica que recebe |
| Lumen | Sentinela Arcana | Fogo | Água | Cura outros constructos |
| Era das Coroas | Cavaleiro Oco | Terra | Vento | Escudo: só recebe dano pelas costas ou depois de Atordoado |
| Era das Coroas | Coruja Sentinela | Vento | Fogo | Causa Sono e chama reforços |
| Futuro Parado | Drone Congelado | Raio | Terra | Rouba 1 carga de Areia |
| Futuro Parado | Vigia Desfasado | Água | Raio | Fica Desfasado a cada 2 turnos |

No Mundo-Espelho, os inimigos do Presente voltam em versão sombria: elemento Sombra, mais fortes e fracos a Luz, o que deixa o Ren essencial ali.

**Chefe 1: O Pêndulo** (fim do Prólogo, Torre do Relógio)

Ensina a usar Adiantar e a olhar a fila de turnos.

- Um mecanismo gigante com um pêndulo que conta 3 turnos na fila e, no terceiro, varre todo o grupo com um golpe forte.
- O ícone do golpe aparece na fila. Se o grupo usar Adiantar para atacar o pêndulo (alvo separado) antes do golpe, ele trava e o golpe não sai.
- Com 50% do PV, o pêndulo acelera e passa a contar 2 turnos.

**Chefe do Ato III: O Relojoeiro Cinzento**

Testa tudo o que o jogador aprendeu.

- Elemento Sombra: Luz (Ren) e o Eco do Ren fazem dano ×1,5, mas ele também fere o Ren ×1,5.
- Cada golpe dele rouba 1 carga de Areia, e ele usa Parar com a Areia roubada.
- Com 50% do PV, ele usa o Rebobinar dele e desfaz o último combo do grupo. Isso ensina a guardar o combo mais forte para depois desse ponto.
- Se o jogador decidir poupá-lo, a luta acaba com 10% do PV dele, e ele pode entrar no grupo, o que abre os finais em que ele é poupado.

## Como montar no Godot

O sistema cabe em uma cena de batalha que se sobrepõe ao cenário atual, alguns Resources de dados e um gerenciador; a ordem abaixo deixa algo jogável já no passo 3.

**Arquivos**

```
batalha/
  gerenciador_batalha.gd   # barras de tempo, fila, vez de quem, fim da luta
  combatente.gd            # nó de cada lutador: PV, PM, barra, estados
  barra_areia.gd           # cargas e poderes Adiantar/Atrasar/Parar/Rebobinar
  campo_elementos.gd       # as 3 casas e os bônus
  formulas.gd              # dano, cura, acerto, crítico (funções estáticas)
  hud_batalha.tscn         # CanvasLayer: fila, PV/PM, menu, campo, areia
dados/
  ficha.gd                 # Resource: atributos de um personagem ou inimigo
  tecnica.gd               # Resource: nome, PM, área, poder, elemento, efeitos
  encontro.gd              # Resource: inimigos e posições de uma luta
mapa/
  inimigo_mapa.gd          # Area2D: inimigo visível; detecta Vantagem ou Emboscada
```

Com Resources (`.tres`), cada técnica e inimigo vira um arquivo editável no Inspetor do Godot, sem mexer em código.

**O coração do gerenciador**

```gdscript
func _process(delta):
    if pausado_pelo_menu: return  # modo Espera
    for c in combatentes_vivos():
        c.barra += (c.ficha.velocidade + 10) * 2 * c.mult_velocidade() * delta
        if c.barra >= 100:
            c.barra = 100
            fila_prontos.append(c)
    if not acao_em_andamento and fila_prontos.size() > 0:
        var c = fila_prontos.pop_front()
        if c.e_inimigo: await c.ia_agir()
        else: abrir_menu(c)
```

**Ordem de implementação**

1. Resources de dados, o Ren e um Caranguejo-Engrenagem.
2. Barras de tempo e fila de turnos, com ataques automáticos, para testar as fórmulas.
3. Menu com Atacar e Defender, vitória e derrota. **Aqui já dá para jogar.**
4. Inimigo visível no mapa, transição para posições de batalha, Vantagem e Emboscada.
5. Técnicas, PM e áreas (alvo único, linha, círculo, todos).
6. Barra de Areia com Adiantar e Atrasar, e a prévia na fila.
7. Campo de elementos e Ecos.
8. Estados e itens.
9. Lara no grupo e o primeiro combo duplo (Engrenagem Solar).
10. O Pêndulo, como primeiro chefe.
11. Salvar o jogo (passa a guardar nível, XP e equipamento).

**Sprites de batalha**

Cada personagem precisa de 4 animações novas, viradas para o lado: atacar, apanhar, técnica e caído. Dá para usar o mesmo método aprovado da caminhada (um GIF por animação no Gemini, fundo verde, 4 quadros de 96 x 104).
