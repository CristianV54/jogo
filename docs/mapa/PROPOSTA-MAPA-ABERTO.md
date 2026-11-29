# Proposta de mapa aberto (29/11/2026): para aprovação

**Estado: PROPOSTA.** Nada do jogo foi mexido. A imagem é um conceito, desenhado por `tools/mapa/desenhar_proposta_mapa.py`.

![proposta](proposta_mapa.jpg)

## Por que o mapa de hoje não funciona

- **É um corredor:** 1,6 km de largura por 3 km de altura, com as 8 regiões em fila e uma serra reta (em x=330) cortando tudo.
- **Só existe um caminho** entre uma região e a seguinte.
- **As estradas aparecem como linhas finas** e o mapa da tecla M não tem zoom.
- **Os biomas são faixas horizontais.**
- **Os campos são grandes e vazios.**

## O que os jogos de mundo aberto fazem (pesquisa)

1. **Cinco peças de um mapa que a cabeça entende:** caminhos, bordas, bairros (regiões), cruzamentos e marcos. A ideia vem do urbanismo, e a Nintendo usou essas peças para construir o mundo de Zelda: Breath of the Wild.
2. **Marcos altos, vistos de longe** (a Sucker Punch chama de "weenies"): coisas altas que se destacam contra o céu e puxam o jogador.
   - **Aqui:** o vulcão da Cratera de Ignis, com a coluna de fumaça, e o Castelo Imperial na rocha da costa.
3. **Regra do triângulo** (Zelda): morros e montanhas de tamanhos diferentes escondem o que está atrás e revelam aos poucos. O jogador escolhe passar por cima ou contornar.
4. **Estados divididos em regiões, cada uma com bioma próprio** (Red Dead Redemption 2), e não faixas.
5. **Estradas por categoria:** uma via principal larga, estradas de terra e trilhas estreitas. No mapa, cada categoria tem largura e cor próprias, nunca uma linha só.
6. **Pontos de interesse variados e espalhados**, para evitar um mapa vazio e repetido. Não convém encher a tela de ícones: parte deve ser descoberta andando.

## A proposta

- **Tamanho:** 2,4 x 2,4 km, quadrado, com área parecida com a de hoje. Correndo, o Torin atravessa o mapa em uns 5 minutos.
- **Tema geográfico:** o **oeste selvagem** (bando, florestas e fazendas) e o **leste do Império**, separados por uma **serra de fronteira** que tem dois vãos:
  - o **vão de Ferrogris**, guardado pela fortaleza (o caminho da história);
  - um **passo alto**, uma trilha estreita e perigosa que leva ao vulcão.
- **Regiões, onde ficam e o que mudou:**

  | Região | Onde fica | O que muda |
  |---|---|---|
  | Refúgio do Pinhal | sudoeste, no pinhal, perto de um lago | início; 4 saídas em vez de 3 |
  | Pomar Alto | oeste, nos morros | ligado ao Refúgio e ao Bosque |
  | Bosque Velado | noroeste, mata antiga | com a Mina das Correntes nas montanhas do oeste |
  | Acampamento da Ruptura | centro, no planalto | vira o cruzamento do mapa (5 estradas) |
  | Fortaleza de Ferrogris | no vão da serra de fronteira | a porta do Império |
  | Cratera de Ignis | nordeste | vulcão visível do mapa todo |
  | Valdoria | leste, na planície da costa, junto à foz de um rio | sai do fim do corredor |
  | Castelo Imperial | sudeste, numa rocha na costa | visível desde a fortaleza |

- **Rios:**
  - O **Rio Cinzento** nasce na serra, passa entre o Refúgio e a Ruptura e deságua na costa sul.
  - O **Riacho da Névoa** desce do Bosque.
  - O **Riacho do Moinho** passa pelo Pomar e pelo lago.
  - Um rio do Império passa por Valdoria. **Esse ainda não tem nome:** proponho um e espero sua aprovação.
- **Estradas:**
  - A **Estrada Imperial**, de pedra e larga, só existe nas terras do Império.
  - Estradas de terra ligam o oeste, formando um anel, com várias rotas para cada lugar.
  - Trilhas levam à mina, ao lago, à cabana da velha, aos caçadores e ao passo alto.
- **Os 21 povoados de hoje** foram redistribuídos com os mesmos nomes. Os obeliscos de ferro negro e as ruínas viram marcos espalhados.
- **História:** a ordem das missões não muda. As barreiras ficam em pontos naturais (a ponte do Rio Cinzento, o vão de Ferrogris, a estrada de Valdoria e o portão do castelo), mas o oeste inteiro fica aberto desde cedo.

## A tela do mapa (tecla M)

- **Zoom:** roda do mouse ou + e −, em 3 níveis: mundo, região e local.
- **Arrastar** com o mouse para andar pelo mapa.
- **Relevo desenhado** (sombra das montanhas), mata, rios com a largura de verdade e estradas por categoria.
- **Neblina** sobre o que o Torin ainda não visitou.
- **Seta do Torin** apontando para onde ele olha, marcador da missão e **marca do jogador** (clique para fixar).

## Como isso vai para a Unreal

O relevo será exportado como **imagem de altura em PNG de 16 bits**, formato que a Unreal importa como terreno. Estradas, rios, povoados e marcos vão como **tabela de posições**. A tela do mapa será refeita na Unreal, mas usa a mesma imagem de relevo e os mesmos dados.

## Fontes da pesquisa

- [Realism and legibility in open world level design (Game Developer)](https://gamedeveloper.com/design/realism-and-legibility-in-open-world-level-design)
- [A taxonomy of weenies: the landmarks of Ghost of Tsushima (Game Developer)](https://gamedeveloper.com/design/a-taxonomy-of-weenies-the-landmarks-that-define-i-ghost-of-tsushima-i-)
- [Zelda: Breath of the Wild's design is all about triangles (Nintendo Life)](https://www.nintendolife.com/news/2017/10/zelda_breath_of_the_wilds_ingenious_design_is_all_about_triangles_apparently)
- [How Nintendo solved Zelda's open world problem (Game Maker's Toolkit)](https://gmtk.substack.com/p/how-nintendo-solved-zeldas-open-world)
- [Open world level design: the full vision (Game Developer)](https://www.gamedeveloper.com/design/open-world-level-design-the-full-vision-part-2-5-)
- [The POIs diversity rule (MY.GAMES)](https://medium.com/my-games-company/how-to-make-an-exciting-open-world-the-pois-diversity-rule-90de6d748eac)
- [Red Dead Redemption 2 map and regions (GTABase)](https://gtabase.com/red-dead-redemption-2/map-locations)
- [Cartographers play video games: the map in Elden Ring (Stamen)](https://stamen.com/cartographers-play-video-games-a-review-of-the-map-in-elden-ring/)
- [Importing heightmaps in Unreal Engine (Epic)](https://dev.epicgames.com/documentation/unreal-engine/importing-and-exporting-landscape-heightmaps-in-unreal-engine)
