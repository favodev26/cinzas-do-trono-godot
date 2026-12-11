# Cinzas do Trono

RPG de ação 3D em terceira pessoa que mistura fantasia medieval e cyberpunk, desenvolvido em Godot 4.

## Jogar no Windows

Abra o [arquivo do jogo para Windows 64 bits](distribuicao/Cinzas-do-Trono-Windows-x64.zip) no GitHub e clique em **Download raw file**. Extraia o ZIP e dê dois cliques em **Cinzas do Trono.exe**. O executável já inclui o jogo e o motor Godot.

## Abrir o projeto

1. Instale o Godot 4.7.2.
2. Clone este repositório.
3. Importe `project.godot` no Godot.
4. Pressione F5 para executar o jogo.

O projeto inclui três capítulos, quatro missões secundárias, cinco tipos de inimigos, decisões de campanha persistentes e três finais.

## Vale da Fundição

Escolha **Novo jogo** para viver a evacuação da ponte. Ao ouvir o sino, use **E** ou clique em **Puxar a corrente** para erguer a grade e deixar os moradores passarem. A abertura tem cerca de 28 segundos de cena, além do tempo que você passar junto à corrente. Há falas e legendas em português. **Esc** pula a abertura. Se você já tem uma campanha, **Rever prólogo** permite jogar a lembrança e voltar ao menu. **Continuar** retoma o capítulo salvo.

Na oficina, Ivo ouve a bomba da clínica falhar. Acompanhe-o e fale com Lia. Há uma célula no depósito da mina e outra no comboio de Davi. O vale procedural tem 768 metros de lado, 21 destinos e estradas que atravessam o pomar e o pinhal. A semente da campanha determina os arredores da mina, a vegetação e o traçado das rotas. Cinco edifícios têm interiores no mesmo mapa.

Use **M** para consultar o mapa e **E** para conversar ou interagir. A clínica, o comboio, o relé do vau e o arquivo do pedágio fazem parte de quatro missões opcionais. A Catedral guarda o mapa exigido pelo Palácio. Ambos possuem um portão de retorno ao vale. O jogo salva a posição durante a exploração e registra escolhas, descobertas e acampamentos vencidos.

## Controles

- Mouse para girar a câmera e roda para ajustar a distância. A besta mira no ponto central da tela.
- WASD ou setas para mover Nara em relação à câmera. Segure Shift para caminhar.
- Espaço para pular e Ctrl para rolar.
- J ou botão esquerdo: ataque
- K ou botão direito: golpe pesado
- Q: besta
- R: ressonância
- E: interagir

## Estrutura

- `scenes/` cenas de jogo
- `scripts/` lógica, inimigos, campanha e HUD
- `assets/` modelos Blender, modelos exportados, arte e áudio
- `DOCUMENTO_DO_JOGO.md` lore e missões
- `ROADMAP.md` progresso do projeto

Os executáveis locais e cache do editor não fazem parte do repositório. Para gerar uma build, use o preset `Windows Desktop` no Godot.
