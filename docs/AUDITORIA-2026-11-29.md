# Auditoria geral do Reino de Cinzas (29/11/2026)

Escrito em linguagem direta. Para cada ponto eu digo como sei: **rodei** (executei e li a saída), **olhei** (abri a foto) ou **li** (só li o código).

## 0. Como foi feita

- **Rodei:** baixei o Godot 4.7.2 para Linux, só no contêiner de trabalho e não no repositório. A importação do projeto deu **0 erros**. Rodei a suíte de testes sem janela, um teste por vez (resultado na seção 2). Rodei o `diag_borda`, que mede a trava em x=-160.
- **Olhei:** abri o jogo numa tela virtual (renderizador de compatibilidade, por software) e fotografei:
  - a entrada das 8 regiões;
  - 3 vistas aéreas pelo Drone;
  - o mapa (tecla M).

  As fotos ficaram fora do git. **O FPS não pode ser medido aqui**: sem placa de vídeo, o jogo roda a 2 fps. O desempenho real só se mede no Mac.
- **Li:** todo o código de `scripts/` e as cenas principais, além de `tools/`, `docs/`, `assets/ASSETS.md` e o histórico do git. Três leituras rodaram em paralelo: mundo, combate e IA, e processo.

## 1. Veredito em 12 linhas

1. **O jogo abre, carrega e a campanha passa nos testes do início ao fim.** O esqueleto funciona: mundo contínuo, 20 missões, NPCs com rotina, clima, montaria e o Fagulha em 3 fases.
2. **O centro do jogo, o combate, está raso.**
   - Há um golpe só, sem combo, sem bloqueio e sem stamina.
   - O acerto não dá retorno nenhum: nem pausa de impacto, nem som, nem partícula.
   - O rolamento deixa o jogador invulnerável o tempo todo.
3. **Os 4 chefes são inimigos comuns maiores.** Usam o mesmo script, têm um ataque só e "ficam bravos" a 50%. Gorath, Kaelor e Solon são corpos humanos com outra escala e outra cor.
4. **A progressão quase não existe.**
   - Não há forja de verdade nem armadura.
   - Couro, lã e presa não servem para nada.
   - Não há salvar, nem XP, nem dinheiro.
5. **Morrer não custa nada.** O Torin volta ao Refúgio e o chefe continua ferido, então dá para vencer qualquer chefe só por desgaste.
6. **O mapa continua um corredor norte-sul** (olhei o mapa M). O código está preso a esse formato. O mundo aberto exige refazer o chão e a fauna (ver 3.3), e **ainda falta a referência que você mandou**.
7. **O estilo visual está misturado**, e isso quebra a regra "3D suave pintado" (olhei as 8 fotos):
   - árvores e pedras facetadas, em low-poly chapado;
   - carroças e portões feitos de caixa;
   - capim verde-limão;
   - a Cratera inteira tingida de vermelho chapado.
8. **Não há som** (só chuva e trovão sintetizados), **não há menu, pausa nem opções**, e a interface é texto cru preso a 1280x720.
9. **A trava em x=-160 tem causa achada:** um degrau de 0,2 m na emenda do chão.
   - O código abaixa 0,2 m todo vértice do chão do mundo que cai dentro de uma região, e a borda oeste do Refúgio conta como dentro.
   - Rodei: chão a -0,07 m em x=-162 e 0,0 m em x=-160; o Torin para em -160,3.
   - O mesmo degrau deve existir em pelo menos outras 8 bordas.
10. **Dois testes falharam hoje:** o `teste_caca` (causa achada) e o `teste_animais_obstaculos` (bicho atravessando casa e cerca).
    - A causa do `teste_caca` também foi achada: o teste esconde os NPCs, mas deixa os outros bichos. A ovelha às vezes está mais perto do lobo que a vaca, e o lobo morde a ovelha.
11. **O processo de testes engana:**
    - 25 dos 31 testes saem como "sucesso" mesmo quando falham;
    - não existe um comando que rode tudo;
    - vários testes conferem coisas que não existem mais (portais).
12. **Os documentos se contradizem.**
    - Falam de uma branch `fundacao` e de tags que não existem no repositório.
    - O "Estado atual" do CLAUDE.md virou um diário de 1757 caracteres por linha.

## 2. Como está rodando (testes rodados hoje, sem janela)

34 ferramentas rodadas, uma por vez, com o comando `godot --headless --path . --script res://tools/<nome>.gd`.

| Resultado | Testes |
|---|---|
| **Passou** (28) | `teste_missoes`, `teste_cadeia`, `teste_missoes_dados`, `teste_marco3` a `7`, `teste_mundo`, `teste_rio`, `teste_medo`, `teste_sono`, `teste_cartaz`, `teste_queda`, `teste_solidos`, `teste_simulacao`, `teste_rotinas`, `teste_fagulha`, `teste_fagulha_ambientes`, `teste_pulo`, `teste_casas`, `teste_montaria_dano`, `teste_moveis`, `auditoria_mundo` (0), `auditoria_continua` (0), `auditoria_cercos` (0), `auditoria_buracos` (0), `testes_areas_carregam` |
| **Passou, mas não vale** (2) | `auditoria_portais` (confere portais que não fazem mais nada); `teste_inventario` (as checagens passam, mas tem 8 erros de script porque tenta tirar foto sem janela) |
| **FALHOU** (2) | `teste_caca`: "o lobo ataca a vaca", vida 40 → 40 (causa na seção 3.1). `teste_animais_obstaculos`: **64 de 1280 amostras com bicho atravessando** a casa em (-31,7; -19,8) e a cerca do curral do Refúgio. Esse teste não está na lista de falhas conhecidas e **não sei se a falha é nova**: falta rodá-lo no commit antigo. |
| **Aviso** (2) | `auditoria_logica`: 1 problema (a bigorna dentro da forja, o aviso falso já conhecido). `auditar_colisao`: **158 malhas sem colisão**: 60 na Cratera, 19 em Valdoria e quase toda casa do Refúgio aparece uma vez. Como `teste_casas` e `teste_solidos` passam, a ferramenta pode estar desatualizada (ela carrega a região isolada). **Precisa conferir antes de tratar como bug.** |

Tempo total: cerca de 30 minutos, todos rodados em sequência.

Observações:
- "exit=0" não prova nada para 25 desses testes, porque eles saem com 0 mesmo quando falham. Por isso li a linha `RESULTADO` de cada um.
- Os que precisam de janela (fotos, perfis, `teste_jogo`, `teste_inventario`, `teste_camera_casa`, `campanha_jogavel`, `percurso_real`) não entraram.
- Ao abrir o jogo: **51.918 nós** na cena, 14.529 árvores (11.575 só no Bosque) e 1.356 blocos de parede da costa. A carga de 240 quadros levou 144 s, mas por software, então o número não vale para o Mac.

## 3. O que está ruim, por área

### 3.1 Processo e testes (o que me engana e engana você)

| Problema | Prova | Gravidade |
|---|---|---|
| Teste que falha sai com "sucesso" (25 de 31; as 9 auditorias também) | li: `teste_mundo.gd:96-97` termina com `quit(0)` mesmo com falhas | CRÍTICO |
| Não existe um comando que rode a suíte nem CI | li: não há `.github/` nem script de suíte | CRÍTICO |
| Testes de coisa que não existe mais: `auditoria_portais`, `teste_jogo` (portal norte/leste), `testes_areas_carregam` (6 de 8 áreas) | li: no mundo contínuo, `portal.gd:27` retorna sem fazer nada | IMPORTANTE |
| 8 ferramentas testam a região **isolada**, fora do mundo contínuo: a mesma armadilha que escondeu a fauna flutuando no Pomar | li | IMPORTANTE |
| 7 ferramentas nunca fecham (`ver_area`, `ver_cabelos`, `abrir_com_lobo`...) e travariam uma automação | li | MENOR |
| `teste_caca` instável: o lobo escolhe a ovelha porque ela está mais perto | rodei 8 vezes (a vítima foi a ovelha em 2) e ele falhou de novo na suíte de hoje | IMPORTANTE |
| `teste_animais_obstaculos` falhou (bicho atravessa casa e cerca); não está na lista de falhas conhecidas | rodei | IMPORTANTE |
| `auditar_colisao` acusa 158 malhas sem colisão; ferramenta talvez desatualizada | rodei | a conferir |
| `clima.gd:108` sorteia o tempo sem semente fixa: pode deixar `teste_sono` e `teste_medo` instáveis | li (hipótese) | MENOR |

### 3.2 Bugs que quebram o jogo

| Bug | Causa | Prova |
|---|---|---|
| Torin trava em x=-160 (e provavelmente em outras 8 bordas de região) | `terreno_mundo.gd:201` abaixa 0,2 m o vértice da borda; `Rect2.has_point` conta a borda esquerda e a de cima como "dentro" | rodei `diag_borda` |
| Rolamento com invulnerabilidade infinita | `jogador.gd:160-176`: sem recarga nem custo, e o golpe não confere o rolamento | li |
| Torin acerta através de parede e ignora a altura | `jogador.gd:190-209`: só cone e distância | li |
| Mordida do lobo na caça vem de lado e através da cerca (quebra uma lei do jogo) | `inimigo.gd:173-180` não confere frente nem parede | li |
| Inimigos atravessam NPCs, bichos e o Fagulha | `inimigo.gd:49`: a máscara de colisão não inclui a camada 8 | li |
| Inimigo persegue para sempre e em linha reta, sem contornar | `inimigo.gd:103-108,165-172`: não há volta de PERSEGUINDO para PARADO nem navegação | li |
| Flecha do arqueiro acerta na hora: não dá para desviar | `inimigo.gd:117-119` | li |
| O Fagulha voa a 0, 3 ou 8 m **absolutos**: afunda ou flutua em terreno alto (quebra a lei do `chao_em`) | `fagulha.gd:152,159` | li (hipótese de efeito) |
| Morrer não reinicia o chefe | `jogo.gd:221-226` | li |
| F1 a F11 (teleporte, Drone) ficam ligados no jogo final | `jogo.gd:64`, `admin.gd` | li |
| Ignis-Maw "ataca" tocando a animação de corrida | `ignis_maw.tscn` | li |

### 3.3 Mundo e mapa

- **Corredor norte-sul (olhei o mapa M):** um retângulo estreito, regiões em fila e uma serra em x=330 cortando tudo.
- **Por que mudar é difícil (li):**
  - Cada região é um quadrado com chão próprio, encaixado num buraco do chão do mundo.
  - Os biomas são faixas de z escritas à mão (`biomas.gd:33-66`, repetidas em `capim_do_mundo.gd`).
  - A fauna fica em retângulos fixos (`fauna_do_mundo.gd:19-34`), e há números do mapa espalhados fora do `mundo_dados.gd`.
- **Para um mundo aberto de verdade:**
  - um chão único, com as regiões "carimbadas" nele, em vez de chãos separados (isso também elimina a classe de bug da emenda);
  - biomas lidos de um mapa de dados;
  - o conteúdo de cada região posicionado por âncoras guardadas nos dados.
- **Espaço vazio (olhei):** a maioria das fotos de entrada mostra um campo grande e vazio, só com capim. No Castelo, em Ferrogris e em Valdoria, o que se vê de longe são muralhas lisas.

### 3.4 Visual (olhei as fotos)

- **Estilo misturado:**
  - personagens Quaternius (bons);
  - pinheiros e pedras facetados, em low-poly chapado (Bosque Velado e Acampamento da Ruptura);
  - carroças de caixa (Valdoria, `valdoria.gd:90-102`, `barreira.gd:151-167`), embora o kit tenha `Prop_Wagon`;
  - portões, torres, poço, canil e galinheiro de caixa no Refúgio (`vila_refugio.gd`).

  Pela regra do CLAUDE.md, a caixa que finge ser o modelo final é placeholder escondido.
- **A flecha é um `BoxMesh`** sem iluminação (`efeitos.gd:60-70`): também é placeholder escondido.
- **Animais:** a cor continua chapada; o lobo, comprido demais; a galinha, os dragões e as pessoas não têm olhos conferidos. É o que a sessão de 23/11 já tinha listado e nada disso mudou.
- **Cor:** o capim verde-limão destoa do chão. A Cratera é um vermelho chapado, sem textura. Ferrogris é cinza chapado.
- **Interface:** ColorRect e Label sem arte (`hud.gd:3`). As posições estão fixas para 1280x720 e o `project.godot` não tem `[display]`, então em outra tela o layout quebra.

### 3.5 Combate, chefes e progressão (li)

- **Golpe:** um golpe só (`Sword_Attack`), dano no 0,5 s e 1 s travado. Não há forte, combo, aéreo, bloqueio, aparar, mira travada nem stamina.
- **Acerto:** nenhum retorno no inimigo. O lobo nem tem animação de dano (`anim_dano = ""`), e o chefe não recua.
- **Chefes:** as "fases" que existem são roteiro da área, não padrão de ataque:
  - Kaelor solta cães e guardas;
  - Vane, brasas;
  - Solon, escudo e um Fagulha que mergulha.
- **Progressão:** os "upgrades" são bônus fixos dados por missão (`jogo.gd:318-329`). Lã, aço e o excedente de ferro estão escritos como "ainda sem uso".
- **Faltam:** salvar e carregar (não há nenhum `user://` no código), checkpoint e tela de morte.

### 3.6 Som, menus e controle

- **Som:** não há som de golpe, passo, rugido nem música. A pasta `assets/audio` não existe.
- **Menus:** não há menu principal, pausa nem opções.
- **Teclas:** são lidas cruas (`KEY_W`), sem `[input]` no projeto. Não dá para remapear nem usar controle.

### 3.7 Código (li; nada foi apagado)

- **Código morto:**
  - `scripts/mundo/arena_chefe.gd` (336 linhas) e `povoador.gd`;
  - todo o sistema de portais (`portal.gd`, sinal `pediu_troca`);
  - `Clima.eh_noite`;
  - os sinais `area_carregada` e `chefe_derrotado`, que ninguém escuta;
  - três `if ...: pass`.

  **Preciso do seu OK para remover.**
- **Três gerações de região convivem:**
  - Refúgio, Pomar e Bosque reimplementam o que `AreaAberta` já faz;
  - o laço de floresta existe em 4 cópias, `_npc` em 4 e `_animal` em 3;
  - "em que região está o ponto" foi escrito 6 vezes.
- **Estado estático compartilhado:** `VilaRefugio`, `Costa`, `VegetacaoRasteira` e `Mundo.ativo` guardam estado estático. Só funcionam porque as áreas são montadas em fila.
- **Referência direta em vez de sinal:**
  - `get_first_node_in_group("jogador")` em cerca de 20 scripts, alguns a cada quadro;
  - o grupo `"jogo"` usado para chamar o diálogo;
  - campos privados de outro script sendo escritos (`bosque_velado.gd:513`, `inimigo.gd:155`).
- **Carga pesada:**
  - o chão do mundo tem cerca de 310 mil vértices, e cada um consulta 21 áreas, as estradas, os rios e a costa;
  - a colisão do chão é um trimesh gigante;
  - cada árvore das regiões tem um colisor próprio;
  - cada módulo de casa é uma instância com material duplicado.

### 3.8 Repositório, documentos e licenças

- **Branches e tags:**
  - `fundacao` e `main` **não existem** no remoto, que só tem `reconstrucao` e a branch desta sessão.
  - As tags `baseline-reconstrucao` e `checkpoint-antes-titulo-e-dialogos` **não existem**. O commit `96c0557` existe, então a tag pode ser recriada.
  - A regra "nunca commitar na fundacao" aponta para o vazio.
- **Contradições:**
  - A SESSAO de 23/11 diz "nada commitado", mas os commits `edf2fcf` e `e428f51` existem.
  - O CLAUDE.md diz "faltam galinha, urso, cão de guerra", mas eles existem.
  - O ASSETS.md diz que o lobo é feito "sobre o pug", mas hoje é o Wolf do Quaternius.
  - O CLAUDE.md fala em "dia e noite" e, na mesma linha, lista "ciclo do dia" como pendência.
  - O README diz "K rolar", enquanto o ASSETS diz "Espaço".
- **Repetição:**
  - 58 relatórios `RELATORIO_*` em `docs/auditoria`;
  - `docs/ajustes/LISTA.md` e `docs/auditoria/AJUSTES_LISTA.md` são idênticos.
- **Arquivo gerado commitado:** `assets/animations/ual/ual1_biblioteca.res` muda a cada importação e sempre suja o git.
- **Licença:**
  - Fagulha, Filhote de Asa e Ignis-Maw saem de uma base de dragão de autor desconhecido ("gratuita segundo o usuário"). **Isso bloqueia uma publicação.**
  - Faltam os arquivos de licença das armas, dos animais, dos móveis e dos personagens.
  - 6 itens não têm linha no ASSETS.md.
- **Caminhos do Mac:** `tools/bancada.gd:7` (`/Users/.../Desktop`), os geradores de `tools/criaturas` (`/Volumes/Extreme SSD`) e `/Applications/Blender.app`. Nenhum asset pode ser regenerado em outra máquina.
- **Tamanho:** o `.git` tem 145 MB mesmo num clone raso, sem Git LFS. Cada personagem regenerado soma cerca de 10 MB.

## 4. Processos parados

| Processo | Parou onde |
|---|---|
| Percurso real Refúgio→Castelo | REPROVADO desde 23/11 (trava em x=-160; a causa está achada nesta auditoria) |
| Mapa aberto | parado, à espera da sua referência de mapa |
| Textura e animação dos animais | nada feito desde 23/11 |
| Árvores, capim, drops no chão, casas repetidas, vilas | só fotografados |
| Forja da Brenn, uso de couro/lã/presa, salvar | nunca começados (estão no "Próximo" do CLAUDE.md desde 21/11) |
| Chefes com modelo próprio | parado: falta o modelo de Gorath, Kaelor e Solon |
| Merge da `reconstrucao` | parado, e o destino (`fundacao`) nem existe |
| `teste_caca` | instável desde o commit 456cf7d (causa achada) |

## 5. Plano

Regras do plano:
- Blocos pequenos, cada um com critério de sucesso escrito antes de começar.
- Nada é "pronto" sem a suíte inteira, a varredura do Drone e a foto do que mudou.
- Cada bloco é aprovado por você antes de eu começar.
- Os animais passam pela bancada isolada.

### Fase 0: arrumar a casa (não muda o jogo)
1. **Testes que falham saem com erro.**
   - Todos os testes e auditorias passam a terminar com `quit(1)` quando falham, com a mesma linha `RESULTADO`.
   - Criar `tools/rodar_suite.sh` com tempo limite por teste e um resumo.
   - *Critério:* a suíte roda com um comando. Quebrar de propósito um teste faz a suíte sair com 1.
2. **Aposentar ou consertar os testes obsoletos.**
   - `auditoria_portais` e `testes_areas_carregam` saem; `teste_jogo` é reescrito sobre o mundo contínuo.
   - Os testes de região isolada passam a rodar no mundo inteiro.
   - Os 7 que nunca fecham ganham `quit`.
   - *Critério:* nenhum teste confere coisa que não existe.
3. **Documentos.**
   - O "Estado atual" do CLAUDE.md vira 10 linhas; o histórico vai para `docs/HISTORICO.md`.
   - Corrigir as contradições e definir qual branch é a base. Hoje é `reconstrucao`; você decide.
   - Recriar a tag `baseline-reconstrucao` em `96c0557`.
   - Juntar as LISTAs duplicadas e mover os 58 relatórios antigos para `docs/auditoria/antigos/`.
4. **Caminhos do Mac** viram configuração (uma variável ou um arquivo local fora do git).
5. **`ual1_biblioteca.res`:** parar de regravar a cada importação, ou tirar do git.

### Fase 1: bugs que quebram o jogo
1. Degrau da emenda (x=-160 e as outras bordas).
   - *Critério:* `diag_borda` passa direto; `percurso_real` Refúgio→Castelo **APROVADO**; e uma varredura nova que anda por **todas** as bordas de região sem travar.
2. `teste_caca` estável, escondendo os outros bichos e escolhendo a vítima de forma justa.
   - *Critério:* 10 de 10 rodadas passam.
3. Bicho atravessando casa e cerca (`teste_animais_obstaculos`). Antes de corrigir, conferir com `auditar_colisao` se a ferramenta está desatualizada ou se falta colisão de verdade.
   - *Critério:* 0 violações; `auditar_colisao` rodando no mundo contínuo com 0 itens ou com uma lista de exceções justificadas.
4. Combate justo:
   - rolamento com janela curta de invulnerabilidade e recarga;
   - golpe do Torin conferindo parede e altura;
   - mordida da caça só pela frente e sem parede;
   - inimigos colidindo com seres.
   - *Critério:* testes novos para cada lei, mais o `teste_simulacao`.
5. IA:
   - o inimigo desiste e volta ao posto;
   - contorna obstáculo com o NavigationServer, que os NPCs já usam;
   - a flecha vira projétil que voa e pode ser desviado.
   - *Critério:* lobo atrás de uma cerca contorna em vez de empurrar, provado em teste e foto.
6. O Fagulha usa `Mundo.chao_em` para a altura.
   - *Critério:* foto do Fagulha nas 3 fases no alto de um morro e num vale.
7. Morte com checkpoint: o chefe volta com vida cheia. As teclas F1 a F11 ficam desligadas fora do modo de teste.

### Fase 2: salvar e carregar
- Salvar missão, inventário, vida, posição, fase do Fagulha, barreiras abertas e hora.
- Salvamento automático ao fim de cada missão e ao dormir.
- *Critério:* um teste salva, fecha, abre e confere cada campo.

### Fase 3: combate de verdade (o centro do jogo)
1. Combo de 3 golpes mais um golpe forte, com stamina.
2. Retorno do acerto: pausa curta de impacto, piscar, recuo, tremor de câmera e partícula. O som entra na Fase 7.
3. Mira travada no inimigo (lock-on).
4. Inimigos com aviso antes do golpe (telegrafia) e animação de dano.

*Critério:* uma "bancada de combate" (chão plano, o Torin contra um lobo e um guarda) com fotos de cada golpe e um teste que mede dano, stamina e tempo de invulnerabilidade.

### Fase 4: chefes
- Um chefe por bloco, começando por Gorath: 3 padrões de ataque com aviso, 2 fases e uma arena.
- **Falta o modelo de Gorath, Kaelor e Solon.** Preciso que você aprove a fonte (Blender ou um pacote baixado).

### Fase 5: progressão
- A forja da Brenn transforma couro, lã, presa e minério em armas e armaduras com números visíveis.
- Venda nos mercadores.
- A armadura aparece no corpo do Torin.
- *Critério:* um teste forja, equipa e mede o dano e a defesa, com foto da armadura no corpo.

### Fase 6: mundo aberto (depende da sua referência)
1. Chão único com regiões "carimbadas" e biomas lidos de um mapa de dados. Isso acaba com a classe de bug da emenda.
2. Redesenhar o mapa conforme a referência, sem corredor: várias rotas e regiões que se tocam.
3. Unificar as regiões numa base só (floresta, gente, bichos, chefe), apagando as cópias. Para apagar, preciso do seu OK.

*Critério:* a varredura do Drone com 0 críticos, o `percurso_real` aprovado e fotos aéreas mostrando o mundo aberto.

### Fase 7: visual, som e interface
1. **Decisão de estilo (sua).** Trocar os pinheiros e pedras facetados e as caixas por modelos de pacote no mesmo estilo dos personagens, ou redefinir "3D suave pintado".
2. Animais na bancada, um por vez: textura, cor, olhos e animação, começando pelo lobo.
3. Capim, árvores, a Cratera e Ferrogris com textura em vez de cor chapada.
4. Interface com arte e escala para qualquer tela, menu principal, pausa e opções.
5. Ações no mapa de entrada do Godot (remapear teclas e jogar com controle).
6. Som: golpes, passos, ambiente e música. **Baixar só com o seu OK** (CC0).

### Fase 8: repositório
- Git LFS para os `.glb` e as texturas grandes.
- Arquivo de licença de cada pacote.
- Resolver a licença dos dragões antes de qualquer publicação.

## 6. Decisões que só você pode tomar

1. **A referência do mapa aberto:** mande o arquivo de novo (imagem neste chat ou caminho no repositório).
2. **A ordem das fases.** Proponho 0 → 1 → 2 → 3 → 4 → 5 → 6 → 7, deixando o jogo justo e jogável antes de refazer o mapa. A alternativa é começar pelo mapa aberto (Fase 6) logo depois da Fase 1, porque refazer o chão muda muita coisa.
3. **O estilo visual:** trocar as árvores, pedras e caixas para ficar igual aos personagens, ou redefinir a regra.
4. **Licença do dragão:** procurar outra base de dragão ou confirmar o autor.
5. **Remoção de código morto:** autorizar a remoção da lista da seção 3.7.
6. **A branch base:** a `reconstrucao` passa a ser a base oficial, ou criamos uma `main` a partir dela?

## Fotos desta auditoria

Estão em `docs/auditoria/fotos_2026-11-29/`. Foram tiradas com o renderizador de compatibilidade, por software, então a luz pode diferir um pouco do Mac.
- `jogo_inicio.jpg`: o início do jogo no Refúgio.
- `folha_regioes.jpg`: a entrada de cada região, da esquerda para a direita e de cima para baixo: Ruptura, Bosque, Castelo, Cratera, Ferrogris, Pomar, Refúgio e Valdoria.
- `folha_aereo_mapa.jpg`: as vistas aéreas pelo Drone (Bosque e Valdoria saem cobertos de neblina) e o mapa M, que mostra o corredor.

## 7. Atualização no mesmo dia: o destino é a Unreal

O Cristian confirmou: depois daqui, o jogo vai para a **Unreal Engine** e será terminado lá. O código (GDScript) **não vai junto**: será refeito em Blueprint ou C++. Daqui vai o jogo **decidido, testado e exportável**: modelos, animações, mapa, dados das missões, números do combate e o documento de cada sistema.

Mudanças no plano:
- **Menus continuam no plano**, simples e funcionando: menu principal, pausa, opções, salvar/carregar e tela de morte. Servem para jogar e testar aqui e viram o desenho das telas que serão refeitas na Unreal. Só não vale gastar tempo com arte final de interface no Godot.
- **Sai do plano:** desempenho específico do Godot, reorganização interna do código só por limpeza, e a "sensação" fina do combate (pausa de impacto, tremor). No combate vale decidir os golpes, o combo, os padrões dos chefes e registrar os números.
- **Fase nova, "Pacote para a Unreal":**
  - relevo em PNG de 16 bits;
  - tabelas de posição de casas, árvores, povoados, NPCs, bichos, estradas e rios;
  - missões, diálogos e itens em tabela;
  - modelos conferidos e com licença;
  - um documento de cada sistema.
- **Mapa:** a proposta está em `docs/mapa/PROPOSTA-MAPA-ABERTO.md` e espera aprovação.

## 8. O que foi feito no mesmo dia (o Cristian pediu para fazer tudo sem esperar aprovação)

Cada bloco foi testado e commitado na branch `claude/blissful-hamilton-x79asp`. O método está entre colchetes: [rodei], [olhei a foto], [li].

| Bloco | O que mudou | Prova |
|---|---|---|
| Testes | Todo teste e auditoria sai com 1 quando falha. `tools/rodar_suite.sh` roda tudo. Saíram os portais mortos (`portal.gd`, `arena_chefe.gd`, `povoador.gd`, `auditoria_portais`, `teste_jogo`). O `teste_caca` esconde os outros bichos. O `teste_animais_obstaculos` foi atualizado: ele punha uma vaca dentro do depósito e não sabia da saída oeste. | [rodei] a suíte (seção 9) |
| Trava nas bordas | O vértice do chão do mundo em cima da borda de uma região não desce mais 0,2 m (`terreno_mundo.gd`). | [rodei] `teste_borda`: 12 de 12. Sem a correção travavam 4 bordas (Pomar, Ferrogris e as duas da Estrada Imperial) |
| Bigorna e Brenn | A bigorna estava dentro da parede da forja: saiu. A Brenn foi para o outro lado dela. | [rodei] `auditoria_logica` 0 e `teste_rotinas` |
| Combate | Combo de 3 golpes, golpe forte, fôlego, rolamento que protege só 0,4 s, mira travada (Q), pausa de impacto e tremor no acerto. Golpe não atravessa parede nem acerta outro andar. | [rodei] `teste_combate` 18 de 18; [olhei] a mira sobre o lobo |
| Inimigos | Só persegue quem vê; contorna parede; desiste longe e volta curado; aviso (!) antes de atacar; postura de chefe quebra com o golpe forte; colidem com gente, bicho e Fagulha; flecha voa (dá para desviar); mordida da caça só pela frente e sem cerca. | [rodei] `teste_combate`, `teste_caca`, `teste_marco5` |
| Fagulha | A altura conta a partir do chão (`Mundo.chao_em`), não de zero. | [li]; `teste_fagulha` e `teste_fagulha_ambientes` passam |
| Salvar | `scripts/jogo/salvamento.gd`. Salva sozinho no fim de cada missão, ao derrotar chefe e ao forjar, e pela pausa. Carregar refaz a campanha pelos caminhos do jogo, em silêncio. | [rodei] `teste_salvar` 16 de 16 |
| Morte | Tela "Torin caiu", volta ao último ponto salvo, chefes feridos voltam inteiros. | [rodei] `teste_salvar`; [olhei] a foto |
| Menus | Menu principal (só quando o jogo é aberto de verdade; os testes seguem sem menu), pausa (Esc), opções (volume, sensibilidade, tela cheia). | [olhei] as fotos |
| Admin | F1 a F11 só existem na versão de desenvolvimento (`OS.is_debug_build()`). | [li] |
| Mapa (M) | Reescrito: relevo com sombra, zoom (roda, + e -), arrastar, C centraliza, estradas com largura e borda (Imperial de pedra), rios na largura real, neblina do não visitado (vai no jogo salvo), marca do jogador (botão direito). | [olhei] as fotos de mapa inteiro e de perto |
| Mundo | 5 estradas novas ligam os povoados do norte e do sul (antes 6 povoados não tinham caminho). A serra da fronteira deixou de ser reta. | [rodei] `auditoria_cercos`, `auditoria_continua`, `auditoria_buracos`, `auditoria_logica`, `teste_mundo` e `drone_auditoria` (0 achados) |
| Forja | Forja da Brenn (E na bigorna): gibão, fio de presa, manto, placas de aço e guarda de aço, com couro, lã, presa e aço imperial. Itens sem uso ganharam uso. | [rodei] `teste_forja` 10 de 10; [olhei] a foto |
| Unreal | `tools/exportar_unreal.gd` grava `exportar_unreal/`: relevo RAW 16 bits, posições de tudo, missões, itens, números do combate, malhas geradas em .glb e LEIA-ME. | [rodei] |
| Docs | CLAUDE.md (estado curto, histórico em `docs/HISTORICO.md`), README, LEIS-DO-JOGO, MAPA-DO-TRABALHO e ASSETS.md (lista única de pendências de modelo). | [li] |

**O que NÃO foi feito, e por quê:**
- **Mudar as regiões do Império de lugar, como na proposta.** Cada área do Império foi construída com entrada ao sul e saída ao norte (estradas, portões, escadarias). Pô-las lado a lado pede refazer o interior de cada uma. Ficou a rede de estradas do oeste e a serra recortada.
- **Relevo de verdade.** O chão vai de -5 a 12,6 m; as serras são rochas. Na Unreal o terreno pode ser esculpido sobre o relevo exportado.
- **Modelos novos** (chefes, flecha, golpes de espada), **som** e **textura dos animais.** Pedem baixar ou modelar arquivos, e a regra é só com o OK do Cristian.
- **Estilo visual unificado.** Depende da decisão de estilo (seção 6).

## 9. Suíte final (rodada em 29-30/11/2026, `tools/rodar_suite.sh`, sem janela)

```
teste_missoes | PASSOU | 33s
teste_cadeia | PASSOU | 41s
teste_missoes_dados | PASSOU | 25s
teste_marco3 | PASSOU | 43s
teste_marco4 | PASSOU | 59s
teste_marco5 | PASSOU | 97s
teste_marco6 | PASSOU | 100s
teste_marco7 | PASSOU | 90s
teste_mundo | PASSOU | 33s
teste_rio | PASSOU | 29s
teste_medo | PASSOU | 60s
teste_sono | PASSOU | 46s
teste_cartaz | PASSOU | 25s
teste_queda | PASSOU | 30s
teste_caca | PASSOU | 53s
teste_solidos | PASSOU | 130s
teste_simulacao | PASSOU | 41s
teste_rotinas | PASSOU | 53s
teste_animais_obstaculos | PASSOU | 14s
teste_fagulha | PASSOU | 48s
teste_fagulha_ambientes | PASSOU | 110s
teste_pulo | PASSOU | 8s
teste_casas | PASSOU | 42s
teste_montaria_dano | PASSOU | 77s
teste_inventario | PASSOU | 30s
teste_moveis | PASSOU | 35s
teste_borda | PASSOU | 215s
teste_salvar | PASSOU | 60s
teste_combate | PASSOU | 61s
teste_forja | PASSOU | 26s
auditoria_continua | PASSOU | 31s
auditoria_cercos | PASSOU | 29s
auditoria_buracos | PASSOU | 27s
auditoria_logica | PASSOU | 25s
SUITE TUDO PASSOU
```

Mais `drone_auditoria -- reconstrucao_2911`: 0 bloqueadores, 0 críticos, 0 visuais, 0 menores (`docs/auditoria/RELATORIO_reconstrucao_2911.md`).

## 10. Pontos fracos atacados em 30/11/2026

O Cristian pediu para ajustar os pontos fracos. Tudo o que foi baixado é **CC0** (domínio público) e está registrado em `assets/ASSETS.md` e `assets/audio/LICENCAS.md`.

| Ponto fraco | O que foi feito | Prova |
|---|---|---|
| Um golpe de espada só | Universal Animation Library 2 (Quaternius). Combo com os golpes A, B e C, golpe pesado e bloqueio (H). O instante do impacto foi medido no esqueleto. | [rodei] `teste_combate` |
| Sem som | 43 efeitos e 3 músicas do OpenGameArt. O nó `Sons` toca golpe, acerto, bloqueio, passo, rolamento, item, mordida, rugido, uivo e forja. A música muda: vila, exploração ou chefe. | [rodei] `teste_som` |
| Árvores e pedras facetadas | Stylized Nature MegaKit no lugar delas, na mesma altura e com a mesma colisão. Há variações e o nível de detalhe do próprio kit. | [olhei] `docs/validacao/pontos_fracos/natureza_kit.jpg`; [rodei] `teste_solidos`, `auditoria_logica` |
| Carroças de caixa | `Prop_Wagon` do kit da vila (Valdoria e a barreira). | [li] |
| Chefes sem silhueta | Gorath: picareta gigante e ombreiras. Kaelor: escudo e ombreiras de aço. Solon: ombreiras douradas. Cada um tem um golpe próprio da UAL2. | [olhei] `chefes_frente.png`, `chefes_golpe.png`; [rodei] `teste_marco4`, `5` e `7` |
| Chão plano | Montanha de até ~38 m sob as serras, com encosta abaixo de 45°. Ela baixa nos vãos, perto de regiões, estradas, rios, povoados e costa. | [rodei] `drone_auditoria` com 0 achados e as auditorias do mundo; [olhei] `serras_relevo.jpg` |
| Animais | **Defeito antigo:** vaca, cavalo, ovelha e porco saíam brancos; corrigido, e a pelagem sorteada voltou. Sombra suave no lugar das faces chapadas. Lobo encurtado (1,9 m com o rabo). | [olhei] `animais_cor_e_sombra.jpg` e `lobo_proporcao.jpg`; [rodei] `teste_caca`, `teste_montaria_dano` |
| Inimigo repetindo ataque sem animação | O golpe recomeça a cada ataque. | [li] |

**Ainda não feito:**
- **Flecha:** o pacote de armas com flecha fica no Google Drive, que recusou o download por cota excedida (tentei duas vezes).
- **Império em fila:** pede refazer o interior de cada área.
- **Torres, portões e poço do Refúgio:** continuam de caixa (o kit não tem esses modelos).
- **Licença dos dragões.**

**Suíte final de 30/11** (`tools/rodar_suite.sh`): 40 de 40 passaram.
```
teste_missoes | PASSOU | 36s
teste_cadeia | PASSOU | 44s
teste_missoes_dados | PASSOU | 29s
teste_marco3 | PASSOU | 47s
teste_marco4 | PASSOU | 63s
teste_marco5 | PASSOU | 100s
teste_marco6 | PASSOU | 104s
teste_marco7 | PASSOU | 94s
teste_mundo | PASSOU | 45s
teste_rio | PASSOU | 32s
teste_medo | PASSOU | 64s
teste_sono | PASSOU | 53s
teste_cartaz | PASSOU | 29s
teste_queda | PASSOU | 34s
teste_caca | PASSOU | 57s
teste_solidos | PASSOU | 133s
teste_simulacao | PASSOU | 45s
teste_rotinas | PASSOU | 53s
teste_animais_obstaculos | PASSOU | 14s
teste_fagulha | PASSOU | 53s
teste_fagulha_ambientes | PASSOU | 114s
teste_pulo | PASSOU | 8s
teste_casas | PASSOU | 42s
teste_montaria_dano | PASSOU | 81s
teste_inventario | PASSOU | 35s
teste_moveis | PASSOU | 39s
teste_borda | PASSOU | 228s
teste_salvar | PASSOU | 68s
teste_combate | PASSOU | 69s
teste_forja | PASSOU | 30s
teste_som | PASSOU | 41s
auditoria_continua | PASSOU | 35s
auditoria_cercos | PASSOU | 33s
auditoria_buracos | PASSOU | 29s
auditoria_logica | PASSOU | 28s
SUITE TUDO PASSOU
```

## 11. Mapa, dragão e o que faltava (30/11/2026, segunda rodada)

O Cristian pediu: mapa bonito como mapa de jogo (sem painel do lado), dragão melhor (modelo, montaria, voo) e fazer tudo o que faltava, menos o modelo do Google Drive.

| Pedido | O que foi feito | Prova |
|---|---|---|
| Mapa feio, com painel do lado | Mapa em tela cheia, pintado como aquarela sobre pergaminho: relevo sombreado, mata com arvorezinhas, rios e estradas desenhados, serras em tinta, casinhas com nome, rosa dos ventos, escala, cartuchos de título e missão, dica ao passar o mouse (região e por que está trancada). A parte não explorada fica pergaminho liso. Pintura em pedaços de 4 ms por quadro na thread principal (o jogo não trava ao abrir). | [olhei] fotos do mapa nas 3 aproximações; [rodei] `teste_salvar`, `teste_mundo` |
| Império em fila | Cratera de Ignis foi para leste (x=680); Valdoria e Castelo para oeste (x=500). Estrada Queimada e Estrada Imperial fazem curva; o vão da serra e as barreiras seguem a estrada. | [rodei] `drone_auditoria etapa_zigue` (0 achados), `auditoria_cercos` (todas as regiões e os 21 povoados se alcançam a pé), suíte |
| Dragão "em pé" no voo | A animação `Fly` do modelo é de pairar (tronco ~35° empinado, rabo enrolado para cima). Em voo para a frente o corpo deita até 0,5 rad girando na barriga, e um modificador de esqueleto abaixa o rabo junto. Parado no ar continua pairando. | [olhei] bancada `tools/ver_fagulha_voo.gd` (lado, frente, costas, cima) e fotos no jogo |
| Montaria e voo | Escala por fase 0,7 / 1,0 / 1,5. Voo com inércia (acelera e freia suave), curva mais lenta no ar, inclinação nas curvas, bico sobe e desce com a subida, asas batem mais rápido em velocidade, câmera abre e o campo de visão cresce com a velocidade. No chão, a câmera fica mais baixa e mais perto (não entra na copa). Voando alto, a névoa abre. | [rodei] `teste_fagulha`, `teste_montaria_dano`, `teste_fagulha_ambientes`; [olhei] fotos montado e voando |
| Torres, portões e poço de caixa | Montados com peças do kit da vila: postes, assoalho, vigas, parapeito, telhado cônico de telhas, escada de mão, folhas de porta, travessa de vigas, anel de tijolos, telhadinho e balde. O poço novo vale também para os povoados. | [olhei] fotos do portão leste, da torre e do poço; [rodei] `auditoria_logica`, `teste_rotinas` |
| Som de ambiente, porta e interface | Portas rangem ao abrir e fechar, botões clicam, e há três camadas de fundo CC0: pássaros de dia, grilos à noite e vento no alto. A chuva cala os bichos. | [rodei] `teste_som` (16 verificações) |

**Fotos desta rodada:** `docs/validacao/rodada2_30-11/` (mapa em 3 aproximações, portão, torre, poço, dragão montado, em curva e na bancada de voo).

**Teste ajustado:** em `teste_montaria_dano`, a verificação "Ovelha tocou Death" olhava a animação no instante exato. Com a máquina carregada, a animação às vezes já tinha terminado. Agora confere a última animação tocada (`assigned_animation`). Rodando sozinho, passou com a animação ainda em andamento.

**Achado corrigido:** com a Estrada Imperial na diagonal, a mesa do Posto da Estrada Imperial caiu dentro da pegada da estalagem. A pegada é medida em caixa alinhada aos eixos e cresce com a casa girada. A mesa foi afastada 2,5 m.

**Ainda não feito:**
- **Flecha:** o modelo está no Google Drive (o Cristian pediu para não usar por enquanto).
- **Licença dos dragões.**
- **Torres de pedra das áreas do Império** (`area_aberta.gd`): ainda são caixa.
