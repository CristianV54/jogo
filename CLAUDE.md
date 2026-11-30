# Reino de Cinzas (subtítulo: Sangue e Escamas; pasta: ReinoDeCinzas)

Título oficial: **Reino de Cinzas**. "Sangue e Escamas" é só o subtítulo e não deve aparecer sozinho em código, diálogos ou documentos.

Jogo de ação/RPG em 3ª pessoa, medieval, com dragões. Combate no centro, com evolução de armas e armaduras.
Idioma de trabalho: português do Brasil. Explicar arquitetura em linguagem direta.

## Comece por aqui (para quem abre este repositório pela primeira vez)

Leia `README.md`, depois `docs/AUDITORIA-2026-11-29.md` (auditoria, plano e o que foi feito em 29/11) e `docs/MAPA-DO-TRABALHO.md` (índice de ferramentas, documentos e pendências). Fotos dos ajustes: `docs/ajustes/`.

## Fundação (aprovada)

- **Motor:** Godot 4.7.2 (GDScript), instalado via Homebrew. Comando `godot` no terminal.
- **Blender:** 5.3.0 em `/Applications/Blender.app` (para modelar e ajustar assets).
- **Estilo visual único:** 3D suave pintado. Nenhum outro estilo misturado (nada de low-poly chapado, voxel ou realista).
- **Câmera:** 3ª pessoa.
- **Gênero:** ação/RPG com combate central, forja de armas e armaduras, libertação de territórios, chefes colossais.
- **Referências de tom (só inspiração, nunca cópia de personagem, cena ou nome):** lealdade e ruptura de bando (Red Dead Redemption 2), vínculo com dragão (Como Treinar o Seu Dragão), evolução e território (ARK), combate e chefes (God of War, Ne Zha 2).

## História

- **Mundo:** o Império de Drakkar caça e acorrenta os dragões antigos com artefatos de ferro negro para alimentar uma máquina de guerra. Os dragões não são monstros irracionais: são enlouquecidos e escravizados pelos obeliscos e pelos generais do Império.
- **Protagonista:** Torin, jovem comum, sem título nem linhagem, criado como batedor e lenhador num bando de exilados na fronteira selvagem.
- **Bando:** vive nas florestas e montanhas. Liderado por Vane, que começa protegendo o grupo, mas enlouquece de ambição por roubar o poder dos dragões para si.
- **Virada:** numa caçada, Torin encontra um dragão jovem ferido, Fagulha, e descobre a verdade sobre os dragões.
- **Escalada:** Torin começa do zero, evolui armas e armaduras, liberta territórios selvagens, enfrenta chefes colossais (generais encouraçados, bestas guardiãs, dragões corrompidos) e desafia tanto o Império quanto a traição dentro do bando.

## Nomes

- **Protagonista:** Torin
- **Local inicial:** Refúgio do Pinhal (acampamento do bando)
- **Líder do bando (mentor que vira rival):** Vane
- **Ferreira e aliada:** Brenn
- **Dragão aliado jovem:** Fagulha
- **Império:** Império de Drakkar
- **Chefes principais, em ordem:**
  1. Brutamontes Gorath (guardião da floresta/mina inicial)
  2. General Kaelor (comandante da fronteira do Império)
  3. Ignis-Maw (dragão ancestral corrompido pelo ferro negro)
  4. Imperador Solon (chefe final, castelo central)

Nomes propostos e aceitos por delegação em 29/11/2026: Rio Coroado (rio do Império, na proposta de mapa), Estrada da Beira-Rio, Estrada da Névoa, Estrada do Vale, Trilha da Velha, Caminho do Vale Oculto; peças da forja: Gibão de couro, Fio de presa, Manto de lã, Placas de aço imperial, Guarda e gume de aço.

Mudou um nome? Atualizar aqui e varrer o projeto inteiro. Nomes de outros lugares, bestas comuns e NPCs menores ainda não foram definidos: propor e aprovar antes de usar.

## Leis do jogo e auditoria

Ler `docs/LEIS-DO-JOGO.md` antes de mexer no mundo: as regras que nunca podem ser quebradas e o teste de cada uma. A varredura do mundo todo sem o Torin é `tools/drone_auditoria.gd` (relatórios em `docs/auditoria/`, um por etapa). Branch base: `reconstrucao` (o baseline é o commit `96c0557`; a tag citada em `BASELINE.md` não existe no GitHub). Nunca declarar uma etapa pronta por uma foto só: rodar `tools/rodar_suite.sh` e a varredura.

## Regras de trabalho

### Arquitetura
- Modular e limpa: um sistema por vez (jogador, câmera, combate, inimigo, inventário, forja...). Cada sistema numa pasta própria, com uma responsabilidade clara.
- Sem código morto, sem remendo em cima de remendo. Achou código morto? Avisar, não apagar sozinho.
- Mínimo de código que resolve. Nada de abstração para coisa usada uma vez.
- Comunicação entre sistemas por sinais do Godot, não por referência direta a nós distantes.
- Antes de tocar em código, ler o que já existe. Nunca presumir estrutura.

### Modelos 3D e animações
- Só entram no jogo assets **validados**, dentro de `assets/models/` (um subdiretório por tipo: `personagens/`, `criaturas/`, `armas/`, `cenario/`).
- Cada asset novo ganha uma linha em `assets/ASSETS.md`: origem (Blender, baixado de onde, gerado), licença, estilo conferido, e se tem rig/animações.
- Formato preferido: `.glb`. Animações embutidas no arquivo, **ativadas de forma explícita no código** (nome da animação no `AnimationPlayer`, nunca depender do autoplay).
- Nunca improvisar geometria complexa por conta própria. Se faltar um asset, parar e dizer: "falta o modelo X". Proibido placeholder escondido (caixa, cápsula) fingindo ser o modelo final.
- Se for preciso um stand-in temporário, ele fica **visível e nomeado** como `PLACEHOLDER_...`, listado em `assets/ASSETS.md` como pendência, e nunca conta como tarefa concluída.
- Modelar no Blender e pesquisar modelos no navegador é permitido. Baixar arquivo só com OK do usuário. Todo asset novo tem que passar no estilo "3D suave pintado" antes de entrar.

### Animais e criaturas: bancada isolada (regra do usuário, pedida mais de 5 vezes)
- Todo animal ou criatura nova ou alterada (lobo, cavalo, javali...) é aberta e testada SOZINHA numa cena de bancada: chão plano, sem mundo, sem NPCs, o Torin ao lado como régua. Só depois de aprovada ali ela entra no jogo.
- Na bancada, fotografar de frente, de lado e de costas, parada e andando: textura e cor, tamanho contra o Torin, e se o modelo OLHA para onde anda (frente do modelo = direção da velocidade; nunca andar de costas).
- Testar também correr, atacar e morrer, e abrir a janela para o usuário ver. Teste de lógica sozinho não vale como prova de aparência.
- Defeito visual conhecido não vira "pendência visual": é bug e entra na lista antes de qualquer outra coisa.

### Verificação (nada é "pronto" sem prova)
- Nunca marcar tarefa como concluída sem verificação real: rodar o jogo/cena, ler os **logs** e tirar **captura de tela direcionada** do que foi mudado.
- Mostrar a saída ao usuário. "Parece pronto" não é pronto.
- Declarar sempre o método: li o código, rodei, ou olhei a captura.
- Erro? Atacar a causa raiz. Nunca suprimir erro ou aviso para o build passar.
- Achou defeito na captura? Corrigir e capturar de novo antes de entregar.

### Ritmo
- Trabalhar em **blocos pequenos e testáveis**. Cada bloco tem critério de sucesso escrito antes de começar.
- Salvar o progresso a cada etapa aprovada (commit em português, descritivo). Nunca commitar direto na `main`: criar branch antes de mexer.
- Trabalho que toca vários arquivos: plano primeiro, esperar aprovação.
- Se existir mais de uma interpretação do pedido, apresentar todas. Nunca escolher em silêncio.

## Estrutura prevista (criada só quando o bloco precisar)

```
ReinoDeCinzas/
  CLAUDE.md
  project.godot
  assets/
    ASSETS.md
    models/{personagens,criaturas,armas,cenario}/
    audio/
  scenes/
  scripts/
  docs/
```

## Estado atual (29/11/2026)

O histórico até 24/11 está em `docs/HISTORICO.md`. A auditoria e o que foi feito em 29/11 estão em `docs/AUDITORIA-2026-11-29.md`.

- **Destino:** o jogo vai para a Unreal Engine. Daqui vai o jogo decidido, testado e exportável. O código (GDScript) não vai. Pacote: `tools/exportar_unreal.gd` grava `exportar_unreal/` (relevo RAW 16 bits, posições de tudo, missões, itens, números do combate, malhas geradas; ver `exportar_unreal/LEIA-ME.md`).
- **Branches:** `reconstrucao` é a base no GitHub. Não existem `main` nem `fundacao`, nem tags. Trabalho desta sessão: `claude/blissful-hamilton-x79asp`.
- **Jogável do início ao fim:** 20 missões, 8 regiões, 21 povoados ligados por estradas (rede nova no oeste), Fagulha em 3 fases, montaria, clima, NPCs com rotina e medo.
- **Combate:** combo de 3 golpes (J), golpe forte (L), fôlego (stamina), rolamento com proteção só no começo (K) e mira travada (Q).
  - Golpe e mordida não atravessam parede.
  - Inimigo enxerga, contorna, desiste longe e avisa (!) antes de atacar.
  - Chefe fica tonto com o golpe forte.
  - Flecha voa e dá para desviar.
- **Progresso:**
  - Salvar e carregar (`scripts/jogo/salvamento.gd`), com salvamento automático no fim de cada missão.
  - Morte volta ao último ponto salvo e o chefe ferido volta inteiro.
  - Forja da Brenn (E na bigorna): 5 peças com couro, lã, presa e aço.
- **Interface:** menu principal, pausa (Esc), opções, tela de morte.
  - Mapa (M) com zoom, arrastar, relevo, estradas com largura, neblina do que não foi visitado e marca do jogador.
  - Ainda sem arte final, que será refeita na Unreal.
- **Testes:** `tools/rodar_suite.sh` roda tudo sem janela e sai com 1 se algo falhar. A varredura do mundo é `tools/drone_auditoria.gd` (última: 0 achados).
- **Pendências** (detalhe em `docs/AUDITORIA-2026-11-29.md`):
  - Faltam modelos próprios dos chefes, golpes de espada próprios e o modelo da flecha (`PLACEHOLDER_Flecha`).
  - Licença dos dragões.
  - Textura e animação dos animais; som e música.
  - Estilo visual misturado (pinheiro e pedra facetados, caixas no lugar de carroça e portão).
  - O relevo do chão é quase plano (as serras são rochas, não terreno).
  - A proposta de mapa aberto (`docs/mapa/PROPOSTA-MAPA-ABERTO.md`) só foi aplicada em parte. As regiões do Império ainda seguem em fila, porque cada área tem a entrada ao sul e a saída ao norte.
