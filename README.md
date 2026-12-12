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

## A Baleia do Sino

Escolha **Jogar A Baleia do Sino** no menu para partir diretamente no barco voador de Nara. Também é possível embarcar pelo sino junto à praça da feira. O episódio tem um diário próprio e guarda o progresso no resgate, as entregas e o melhor tempo da regata.

Use **W/S** para avançar ou recuar e **A/D** para virar. As setas também pilotam o barco. A altura acompanha a rota. Pressione **E** para Pinhão chamar o filhote, abrir os fechos de perto ou atracar. Quando a mãe cantar, responda com **1**, **2** e **3** ou clique nas três notas. **E** repete o exemplo. Depois do reencontro, o cais oferece voo livre, uma regata de cinco aros e o correio aéreo da feira.

## Vale da Fundição

**Pinhão, rei por engano** começa na Corrida de Inventos. Aperte **E** para dar corda no galo de Nara. Uma bicada depois, a coroa está na cabeça dele e a carruagem real dispara para o palácio. O objetivo é trazer Pinhão de volta à feira. Alzira tem milho para atraí-lo, e o arquivo da Catedral emite o passe de visita. A abertura tem falas e legendas em português. **Esc** pula a cena.

Escolha **Novo jogo** para iniciar essa campanha. **Continuar** preserva campanhas anteriores. **Rever prólogo** permite jogar a largada sem substituir o progresso. O vale procedural tem 768 metros de lado, estradas que atravessam o pomar e o pinhal e cinco edifícios com interiores exploráveis.

Use **M** para consultar o mapa e **E** para conversar ou interagir. A clínica, o comboio e as encomendas do moinho oferecem missões opcionais. O jogo salva a posição, as descobertas e as escolhas durante a exploração.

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
