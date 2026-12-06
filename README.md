# Infinite Fall

**Infinite Fall** é um jogo de ação roguelite vertical (**Downward Roguelite Action Shooter**) desenvolvido com **Godot 4.7**.

O jogador cai infinitamente, desvia de obstáculos e inimigos, atira para baixo para destruir inimigos, coleta gemas de XP, sobe de nível escolhendo power-ups aleatórios, enfrenta bosses nos finais de cada bioma e tenta bater o maior recorde de distância.

## Características Principais

- **Gênero**: Action Shooter Vertical / Roguelite / Downward Bullet Heaven
- **Plataformas**: Android e PC (Steam)
- **Core Loop**: Cair → Desviar → Atirar → Coletar XP → Level Up → Boss → Morrer e recomeçar
- Biomas com mecânicas únicas: Céu, Oceano, Ruínas e Inferno
- Sistema de power-ups aleatórios (tiro múltiplo, cadência, ímã, escudo, balas perfurantes, etc.)
- Controles adaptados para PC e Mobile
- Modo 3D experimental
- Menu, Settings e Leaderboard (em progresso)

Para o design completo, veja o [GDD.md](GDD.md).

## Como Rodar

1. Instale o [Godot 4.7](https://godotengine.org/download)
2. Clone o repositório:
   ```bash
   git clone https://github.com/rusouza/infinite-fall.git
   ```
3. Abra o Godot e importe o projeto (`project.godot`)
4. Pressione **F5** ou clique em Play

## Controles

### PC
- Movimento lateral: `A`/`D` ou setas
- Habilidade especial (Mutação Dimensional): `Espaço`
- Mira: Mouse (as balas vão na direção do cursor). O disparo é automático.

### Mobile
- Movimento: Toque lateral ou joystick virtual
- Habilidade especial: Dois toques rápidos na tela
- Disparo: Automático no inimigo mais próximo

## Estrutura do Projeto

```
scenes/          → Cenas do Godot (.tscn)
  gameplay/      → world.tscn, world_3d.tscn
  player/        → player.tscn
  ui/            → hud.tscn, menu.tscn, upgrade_menu.tscn
scripts/         → Scripts GDScript (.gd)
assets/          → Fontes, imagens, áudios, etc.
addons/          → Plugins (inclui godot_mcp)
GDD.md           → Game Design Document
.agents/AGENTS.md → Diretrizes e boas práticas de código
```

## Status

Projeto em desenvolvimento ativo. Atualizações recentes incluem melhorias no menu, cena de Settings, conexão de botões de Leaderboard e modo de jogo 3D.

## Documentação

- [Game Design Document (GDD)](GDD.md)
- [Diretrizes do Projeto](.agents/AGENTS.md)

---

Feito com ❤️ no Godot.
