# Cinzas do Trono — registro da revisão 5

A campanha atual, **Pinhão, rei por engano**, está descrita no [README](README.md). Este registro acompanha a campanha anterior.

A campanha jogável começa na Fundição e segue pelo elevador até a Catedral do Véu. Na Catedral, após romper os três selos e vencer os guardas, Nara enfrenta o chefe **Abade de Cobre** diante do altar. Ao derrotá-lo e abrir o arquivo, o jogador descobre o aviso do Coro e decide o destino do mapa do reator.

## Entregas desta revisão

| Entrega | Progresso | Resultado |
| --- | --- | --- |
| Chefe Abade de Cobre | ██████████ 100% | Chefe 3D procedural com ataque de área telegrafado, invocação de Autômatos Sentinela e fase de recarga que expõe o núcleo para dano `1.5x`. |
| Interface de chefe e escolha | ██████████ 100% | Barra de vida do chefe no HUD com alerta de núcleo aberto, revelação do Coro no arquivo e escolha entre Ordem do Véu, Liga das Cinzas ou guardar o mapa. |
| Estado de campanha | ██████████ 100% | `CampaignState` preserva a decisão tomada na Catedral para o capítulo final. |
| Combate expandido (revisão 4) | ██████████ 100% | Golpe pesado com interrupção, besta tecnológica (`Q`) e pulso de Ressonância (`R`). |

## Como jogar

Abra `build/windows/Cinzas do Trono - Revisao 5.exe`.

- **WASD / Setas:** mover em relação à tela
- **Espaço** para pular e **Ctrl** para rolar com uma breve invulnerabilidade.
- **Clique esquerdo / J:** ataque leve (espada curta)
- **Clique direito / K:** ataque pesado (maior dano e alcance; interrompe inimigos)
- **Q:** disparar virote da besta tecnológica
- **R:** pulso de Ressonância (dano em área, atordoamento e cura por inimigo atingido)
- **E:** interagir com selos, elevador e arquivo

## Verificação

A verificação automatizada (`verify_cathedral_boss.gd`) na Godot 4.7.2 validou a sequência completa da Catedral: desativação dos selos, derrota dos guardas, surgimento do **Abade de Cobre**, invocação de autômato, multiplicador `1.5x` com núcleo exposto, limpeza automática de invocações ao derrotar o chefe, desbloqueio do arquivo e registro da escolha em `CampaignState`.

## Próximos marcos da campanha

1. **Reator (O último trono).** Construir o encontro final sob o palácio com Mara Veyr / Eco do Coro, aplicando as consequências da escolha feita na Catedral.
2. **Bairros de Véspera.** Implementar as quatro missões secundárias e os inimigos adicionais do documento de visão.

## Arquivos visuais

As fontes Blender editáveis ficam nas pastas `source` em `assets/characters`. Capturas de referência da revisão 3 estão em `build/fundicao-r3.png` e `build/catedral-r3.png`.
