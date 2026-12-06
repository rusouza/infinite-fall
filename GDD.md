# Game Design Document (GDD): Infinite Fall (Roguelite Edition)

Este documento estabelece a visão de design, as mecânicas principais e o escopo para a reformulação do jogo **Infinite Fall**, transformando-o em um **Downward Roguelite Action Shooter** vertical.

---

## 1. Visão Geral

*   **Título**: Infinite Fall: Roguelite
*   **Gênero**: Action Shooter Vertical, Roguelite, Downward Bullet Heaven
*   **Plataformas**: Mobile (Android) & PC (Steam)
*   **Core Loop**: 
    1.  **Cair** e desviar de obstáculos/projéteis.
    2.  **Atirar para baixo** para destruir inimigos e coletar gemas de XP.
    3.  **Subir de Nível** e escolher Power-ups aleatórios para montar uma *build*.
    4.  **Derrotar Bosses** nas transições de bioma.
    5.  **Morrer e tentar novamente**, buscando recordes maiores.

---

## 2. Mecânicas Principais

### A. Movimentação e Controles
*   **PC**: Movimentação lateral via teclado (`A`/`D` ou setas). Barra de `Espaço` ativa a habilidade especial (Mutação Dimensional).
*   **Mobile**: Movimentação por toque lateral ou joystick virtual. **Dois toques rápidos** na tela ativam a habilidade especial.

### B. Sistema de Combate (Mira Direcional)
*   **PC**: O jogador controla a direção dos disparos usando a **mira do mouse** (as balas vão na direção do cursor). O disparo é automático.
*   **Mobile**: Os disparos são **automáticos e miram no inimigo mais próximo**, simplificando a jogabilidade de toque para que o jogador use apenas um analógico virtual de movimento e foque no desvio.

### C. Sistema de XP e Level Up (Upgrade System)
*   Inimigos destruídos soltam **gemas de XP** de cor roxa/azulada que descem flutuando.
*   Ao coletar XP suficiente para encher a barra de nível:
    *   O jogo entra em pausa parcial.
    *   São apresentadas **3 cartas de melhoria (Power-ups)** aleatórias para o jogador escolher.
*   **Exemplos de Power-ups**:
    *   *Tiro Duplo / Triplo*: Dispara projéteis extras em ângulo.
    *   *Cadência*: Aumenta a velocidade de disparo.
    *   *Ímã*: Aumenta a área de atração de moedas e gemas de XP.
    *   *Escudo*: Absorve um hit a cada 20 segundos.
    *   *Balas Perfurantes*: Os tiros atravessam os inimigos.

### D. Vida e Sobrevivência
*   O jogador começa com 4 corações.
*   Colidir com inimigos ou perigos do bioma reduz corações.
*   Coletar o item de coração rosa (`heart`) recupera 1 vida (se menor que o limite máximo).

---

## 3. Biomas, Inimigos e Bosses

Cada bioma dura uma quilometragem fixa (ex: 2000m). No final do bioma, o scroll de descida trava e o **Boss** emerge do fundo da tela.

### 🌌 1. Céu (Sky)
*   **Mecânica**: Vento lateral empurra o jogador.
*   **Inimigos**: 
    *   *Pássaros*: Voam em zigue-zague rápido.
    *   *Nuvens de Tempestade*: Disparam eletricidade vertical.
*   **Boss**: *O Grande Albatroz* (Faz investidas rápidas de baixo para cima e sopra rajadas de vento que empurram o jogador contra espinhos).

### 🌊 2. Oceano (Ocean)
*   **Mecânica**: Correnteza lateral oscilante e névoa/visibilidade reduzida.
*   **Inimigos**:
    *   *Medusas*: Flutuam lentamente para cima e soltam pequenos choques.
    *   *Peixes-Espada*: Investem horizontalmente cortando o espaço do jogador.
*   **Boss**: *Kraken Abissal* (Lança tentáculos de baixo que bloqueiam áreas e dispara bolhas gigantes).

### 🏛️ 3. Ruínas (Ruins)
*   **Mecânica**: Áreas de desabamento de pedras.
*   **Inimigos**:
    *   *Fantasmas*: Flutuam devagar, mas perseguem a coordenada horizontal do jogador.
    *   *Estátuas Gárgula*: Ficam presas nos cantos da tela e cospem projéteis horizontais.
*   **Boss**: *Golem de Pedra* (Arremessa pedregulhos pesados e soca as laterais da tela, forçando o jogador a se posicionar no centro).

### 🔥 4. Inferno (Hell)
*   **Mecânica**: Dano contínuo de calor e zonas verticais/horizontais cheias de lava ativa.
*   **Inimigos**:
    *   *Demônios de Fogo*: Atiram esferas flamejantes para cima.
    *   *Círculos de Fogo*: Barreiras giratórias indestrutíveis.
*   **Boss**: *Lorde Demônio* (Cria paredes verticais de fogo e chove lava sobre o jogador).

---

## 4. Interface do Usuário (HUD/UI)

O HUD será estendido para exibir:
1.  **Barra de Nível (XP)**: Uma barra horizontal fina no topo da tela, logo abaixo do score.
2.  **Indicador de Nível**: Texto mostrando o nível atual (ex: `LVL 3`).
3.  **Status da Habilidade**: O indicador de recarga do bioma no canto esquerdo.
4.  **Janela de Upgrade**: Tela sobreposta elegante que aparece ao subir de nível para escolher o power-up.

---

## 5. Padrão de Tamanhos de Sprites (Pixel Art)

Todos os sprites devem ser pixel art com **Filter = Nearest** no Godot (já configurado no projeto).

O tamanho do arquivo PNG é o tamanho nativo. O tamanho visual na tela é controlado pela escala do node.

| Tipo de sprite          | Tamanho nativo sugerido | Motivo |
|-------------------------|-------------------------|--------|
| **Player**              | **96×96**                | Equilíbrio entre detalhe da capa/pose e performance. |
| **Inimigos**            | 96×96 ou 128×128         | Podem ser um pouco maiores que o player. Bosses podem ser maiores. |
| **Moedas / Coração / XP** | **32×32 ou 48×48**      | Objetos pequenos. 96×96 ficaria desproporcional. |
| **Efeitos / Partículas** | 16×16 ~ 64×64           | Depende do efeito. |

### Regras adicionais
- Manter proporções relativas consistentes (player ~60–90 px visual, moedas ~24–40 px visual).
- Hitbox do player continua em torno de 30–40 px (não precisa cobrir a capa inteira).
- Spritesheets de animação devem usar o mesmo tamanho por frame.
- Preferir fundo transparente.
