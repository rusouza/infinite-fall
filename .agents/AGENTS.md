# Diretrizes do Projeto: Infinite Fall (Godot 4.7)

Este documento descreve a estrutura do projeto, padrões de código e boas práticas recomendadas para o desenvolvimento do jogo **Infinite Fall**.

---

## 📂 Estrutura do Projeto

O projeto segue uma separação clara entre a representação visual (Cenas) e a lógica de programação (Scripts):

*   **`scenes/`**: Contém todos os arquivos de cena do Godot (`.tscn`).
    *   Exemplo: `hud.tscn`, `menu.tscn`, `player.tscn`, `world.tscn`.
*   **`scripts/`**: Contém todos os scripts GDScript (`.gd`). Os nomes dos arquivos devem idealmente corresponder à cena ou funcionalidade associada.
    *   Exemplo: `player.gd`, `world.gd`, `hud.gd`.
*   **`assets/`**: Contém recursos estáticos como fontes, imagens, texturas, áudios e configurações de recursos (`.tres`).
*   **`addons/`**: Plugins e complementos de terceiros ou ferramentas auxiliares do Godot.

---

## 🛠️ Boas Práticas e Padrões de Código

### 1. Tipagem Estática (Static Typing)
Sempre que possível, utilize tipagem estática no GDScript para evitar erros em tempo de execução e melhorar o auto-complete do editor:
```gdscript
var external_force: float = 0.0
func set_external_force(force: float) -> void:
    external_force = force
```

### 2. Separação de Interface e Lógica
*   Mantenha a lógica de UI/HUD (como pontuação, botões e telas) em scripts dedicados na pasta `scripts/` e conecte-os com sinais (`signals`) ao invés de acessar nós de lógica diretamente.
*   O script `world.gd` deve coordenar a lógica principal do jogo, enquanto `hud.gd` cuida apenas da exibição visual.

### 3. Convenções de Nomenclatura (Naming Conventions)
*   **Arquivos e Diretórios**: `snake_case` (ex: `player_controller.gd`, `main_menu.tscn`).
*   **Variáveis e Funções**: `snake_case` (ex: `var hit_flash_time: float`, `func reset_position()`).
*   **Constantes**: `UPPER_SNAKE_CASE` (ex: `const SIZE = 30`).
*   **Classes/Tipos**: `PascalCase` (ex: `class_name Player`).

### 4. Sinais (Signals)
*   Prefira o uso de sinais para comunicação de baixo para cima na árvore de nós (child-to-parent).
*   Evite caminhos relativos longos (como `get_parent().get_parent().get_node(...)`).

### 5. Ciclo de Vida do Nó
*   Use `_ready()` para inicializações que dependem de nós filhos.
*   Use `_process(delta)` para atualizações de frame ou entrada de usuário que não envolvam física.
*   Use `_physics_process(delta)` para qualquer lógica de movimento baseada em física ou colisões.

---

## 🎨 Diretrizes de Sprites (IMPORTANTE)

**Sempre respeitar os tamanhos abaixo** ao criar ou editar sprites. O projeto usa pixel art com `Filter = Nearest`.

| Tipo de sprite          | Tamanho sugerido   | Motivo |
|-------------------------|--------------------|--------|
| **Player**              | **96×96**            | Equilíbrio de detalhe da capa + performance. |
| **Inimigos**            | **96×96 ou 128×128** | Podem ser um pouco maiores que o player. Bosses ainda maiores. |
| **Moedas / Coração / XP** | **32×32 ou 48×48** | Objetos pequenos. 96×96 ficaria enorme. |
| **Efeitos / Partículas**  | **16×16 ~ 64×64**   | Depende do efeito. |

**Regras adicionais:**
- Fundo transparente (RGBA) obrigatório.
- Player: pose de queda dinâmica com capa fluindo (referência: `assets/sprites/ui/Icone-app2.png`).
- Não escalar sprites de forma inconsistente no código sem motivo.
- Hitbox ≠ tamanho visual.

---

## 🚀 Propostas de Melhoria

1.  **Componentização**: Dividir scripts grandes (como `world.gd` ou `biome.gd`) em componentes menores com responsabilidade única (ex: `Spawner`, `ScoreManager`, `DifficultyManager`).
2.  **Gerenciador de Áudio**: Implementar um Singleton (Autoload) para gerenciar músicas e efeitos sonoros de forma centralizada.
3.  **Sistema de Salvar/Carregar**: Criar um arquivo estruturado para persistir a pontuação máxima (`highscore`) e configurações.
4.  **Localização**: Utilizar chaves de tradução no Godot para facilitar suporte a múltiplos idiomas no futuro.
