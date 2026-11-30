# Pacote para a Unreal (gerado por tools/exportar_unreal.gd)

Tudo aqui sai do jogo do Godot como ele está. O código (GDScript) não vai: os sistemas são refeitos em Blueprint/C++ seguindo `docs/` e os números de `jogo/`.

## Eixos e unidades
- Godot: metros; X = leste, Y = para cima, -Z = norte.
- Unreal: centímetros; X = frente, Y = direita, Z = para cima. Converter: **X_ue = x * 100, Y_ue = z * 100, Z_ue = y * 100.**

## Terreno (Landscape)
- Arquivo: `relevo/relevo_2m.r16` (RAW 16 bits), 821 x 1506 pixels, 2 m por pixel, de norte a sul.
- Altura: de -4.99 m a 43.30 m (faixa de 48.29 m).
- Na Unreal: Landscape Mode > Import from File > `relevo_2m.r16`, resolução 821 x 1506.
  - Escala X e Y: **200** (2 m por pixel = 200 cm).
  - Escala Z: **9.432** (assim os 65535 níveis cobrem a faixa de 48.29 m).
  - Posição Z do Landscape: **-499 cm** (altura mínima, para o zero bater com o do jogo).
- Se a versão da Unreal pedir tamanho padrão de Landscape, complete as bordas com a altura do mar (preto).

## Posições (`mundo/`)
- `regioes.json`, `estradas.json` (pontos do eixo, tipo pedra/terra/trilha), `rios.json`, `povoados.json`, `barreiras.json`, `cristas.json`.
- `objetos.json`: 8413 modelos .glb postos no mundo (caminho do arquivo em `assets/`), com posição, giro em graus e escala.
- `vegetacao.json`: 156906 árvores, pedras e arbustos (tipo, x, y, z, giro, escala). Os tipos estão em `modelos_gerados/*.glb`.
- `seres.json`: 543 NPCs (com falas), animais e inimigos.

## Jogo (`jogo/`)
- `missoes.json`: as 20 missões, objetivos, recompensas e diálogos.
- `itens.json`: itens, descrição, cura e modelo.
- `combate.json`: números do Torin, golpes do combo, fôlego, melhorias e fases do Fagulha.

## Modelos
- Os modelos de verdade estão em `assets/models/` (glb). Personagens usam o esqueleto de 65 ossos da Universal Animation Library (nomes no padrão da Unreal, como `hand_r`); as animações estão em `assets/animations/ual/`.
- Licenças e pendências: `assets/ASSETS.md` (atenção à licença dos dragões).
