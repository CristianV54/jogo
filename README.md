# Reino de Cinzas (subtítulo: Sangue e Escamas)

Jogo de ação/RPG em 3ª pessoa, medieval, com dragões. Godot 4.7.2 (GDScript), renderizador mobile (Metal no Mac). Idioma do projeto: português do Brasil.

Torin, um batedor sem título, descobre que o Império de Drakkar escraviza dragões com ferro negro, salva o dragão jovem Fagulha e enfrenta o Império e a traição do próprio bando (Vane). História e nomes: `CLAUDE.md` e `docs/HISTORIA-E-MISSOES.md`.

## Se você é outro Claude (ou pessoa) abrindo este repositório

**Leia nesta ordem, antes de mexer em qualquer coisa:**
1. `CLAUDE.md`: regras de trabalho, nomes aprovados e estado do projeto. É obrigatório.
2. `docs/AUDITORIA-2026-11-29.md`: auditoria geral, plano e o que foi feito em 29/11 (a sessão anterior está em `docs/SESSAO-2026-11-23.md`).
3. `docs/MAPA-DO-TRABALHO.md`: índice de cada ferramenta de `tools/`, cada documento de `docs/` e as pendências abertas.
4. `docs/LEIS-DO-JOGO.md`: regras do mundo que nunca podem ser quebradas e o teste de cada uma.
5. `assets/ASSETS.md`: origem e licença de cada modelo, mais o registro do que foi construído por marco.

O usuário não é engenheiro: explique em português direto, mostre prova (foto, número, saída de teste) e nunca declare "pronto" sem rodar. Ele se irrita quando se age sem ele mandar e quando se corrige só o ponto que ele aponta. Ver a seção "Regras de trabalho" do `CLAUDE.md`.

## Rodar o jogo

```bash
godot --path . --resolution 1280x720          # cena principal: scenes/jogo.tscn
```

Ao abrir, aparece o menu principal (Continuar, Novo jogo, Opções, Sair). O jogo salva sozinho no fim de cada missão (`user://salvamento.json`).

Teclas: WASD andar, Shift correr, Espaço pular, J golpe (3 em sequência), L golpe forte, K rolar, Q trava a mira, I inventário, M mapa (roda do mouse dá zoom), E falar/montar/forjar, F Fagulha voar, Esc pausa.
Modo Admin (só na versão de desenvolvimento, `scripts/jogo/admin.gd`): F1 a F8 teleportam para cada região, F9 muda a hora, F10 muda o tempo, F11 liga o Drone (câmera livre sem o Torin).

Depois de criar um script com `class_name` novo, rode uma vez `godot --headless --path . --import`, senão o Godot não acha a classe.

## Onde está cada coisa

| Pasta | O que tem |
|---|---|
| `scenes/` | `jogo.tscn` (cena principal), `areas/` (8 regiões), `inimigos/`, `personagens/`, `criaturas/`, `jogador/` |
| `scripts/` | um sistema por pasta: `jogador`, `camera`, `inimigos`, `personagens`, `criaturas`, `mundo`, `missoes`, `jogo`, `interface`, `importacao` |
| `assets/` | modelos `.glb`/`.gltf` (CC0 na maioria), animações; `ASSETS.md` registra a origem de cada um |
| `tools/` | testes, auditorias e ferramentas (cada arquivo começa com um comentário dizendo para que serve) |
| `docs/` | leis do jogo, história, relatórios de auditoria, fotos dos ajustes |
| `wip/` | laboratório fora do Godot (`.gdignore`); não apagar |

O mundo é contínuo: 8 regiões (Refúgio do Pinhal, Pomar Alto, Bosque Velado, Acampamento da Ruptura, Fortaleza de Ferrogris, Cratera de Ignis, Valdoria, Castelo Imperial) ligadas por estradas, com 21 povoados. As posições estão em `scripts/mundo/mundo_dados.gd`.

## Ferramentas que importam

| Para quê | Comando |
|---|---|
| Fotografar cada item num mundo plano (frente, lado, costas, parado e andando) | `godot --path . --resolution 1280x720 --script res://tools/bancada.gd -- depois lobo,vaca` |
| Varredura do mundo sem o Torin (buraco, água, seres no chão) | `godot --headless --path . --script res://tools/drone_auditoria.gd -- nome_da_etapa` |
| Agente que anda do Refúgio ao Castelo com teclas reais | `godot --path . --resolution 1280x720 --script res://tools/percurso_real.gd` |
| Abrir o jogo com um lobo ao lado do Torin | `godot --path . --resolution 1280x720 --script res://tools/abrir_com_lobo.gd` |
| Suíte inteira sem janela (sai com 1 se algo falhar) | `tools/rodar_suite.sh` (ou só alguns: `tools/rodar_suite.sh teste_combate teste_salvar`) |
| Pacote para a Unreal | `godot --headless --path . --script res://tools/exportar_unreal.gd` (grava `exportar_unreal/`) |

## Estado em 29/11/2026 (detalhe em `docs/AUDITORIA-2026-11-29.md`)

Funciona e tem teste:
- Campanha inteira e mundo contínuo com 21 povoados ligados por estradas.
- Combate com combo, golpe forte, fôlego, rolamento e mira travada; inimigos que enxergam, contornam e desistem.
- Salvar e carregar, menus, morte com volta ao ponto salvo.
- Forja da Brenn.
- Mapa com zoom.
- Pacote para a Unreal.

A suíte (`tools/rodar_suite.sh`) e a varredura do Drone passam.

Ainda falta:
- Modelos próprios dos chefes e da flecha, golpes de espada próprios.
- Licença dos dragões.
- Textura e animação dos animais, som.
- Estilo visual unificado.
- Relevo de verdade (o chão é quase plano).
- A parte do Império na proposta de mapa aberto.

## Branches

`reconstrucao` é a base no GitHub (não existem `main` nem `fundacao`). O trabalho de 29/11 está em `claude/blissful-hamilton-x79asp`. Commits em português, descritivos.
