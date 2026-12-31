# Numigam

Projeto para a Godot 4.8 (versão padrão, sem .NET). Abra a Godot, clique em **Importar** e escolha o arquivo `project.godot`. **F5** roda o jogo.

## Onde fica cada coisa

| Quero mudar... | Abra |
|---|---|
| **Ritmo geral das lutas** (dano, cura, velocidade, recargas, ultimate) | `scripts/ritmo.gd` |
| Velocidade, pulo, dano, pente, recarga, tempo de renascer, cura | início de `scripts/jogador.gd` |
| Mapa (luzes, bases, ponto, carga, alvos) | `cenas/arena.tscn`. O modelo é `modelos/arena.glb`. O mapa antigo ficou guardado em `cenas/mapa.tscn`, fora do jogo |
| Modelo de cada herói (o que os outros veem) | pasta `cenas/herois/` (`sebastiao` é Sebastião, `ork` é o Colosso antigo, fora do jogo, `faisca` é Esfaki Ador, `arc` é Arc Predonius, `gel` é Gel Azemn, `taehl` é Taehl Indiganium, `lazaro` é Lázaro, `khirgakk` é Khirgakk, `alwin` é Alwin e `gnomo` é o gnomo do Pebe) |
| Quantos bots colam no mesmo adversário e quanto tempo ficam batendo | `ATACANTES`, `INVESTIDA` e `RESPIRO`, no início de `scripts/bot.gd` |
| Dificuldade do bot (reação, mira, quando foge) | início de `scripts/bot.gd` |
| Vida, dano, recargas, pressão e habilidades de cada herói | `cenas/jogador_ork.tscn`, `jogador_faisca.tscn`, `jogador_rebite.tscn`, `jogador_pebe.tscn`, `jogador_arc.tscn`, `jogador_mergold.tscn`, `jogador_gel.tscn`, `jogador_lazaro.tscn`, `jogador_taehl.tscn`, `jogador_jekel.tscn`, `jogador_sillus.tscn`, `jogador_khirgakk.tscn` ou `jogador_alwin.tscn`, nó `Heroi` (painel Inspetor) |
| Como funcionam a queda de raio, a esfera, o contra-golpe, o circuito, a sombra, a cura, o Ritual do Pryzma e a Gravidade Zero | `scripts/poderes.gd` |
| Câmera e posição das placas | `cenas/jogador.tscn` |
| Nome, vida e escudo acima de aliados e adversários | `scripts/placas.gd` na camada do HUD |
| Dano, raio e velocidade da bomba de Esfaki Ador | início de `scripts/granada.gd` |
| Tempo da batida, folga para acertar e efeito das músicas do Jekel | `cenas/jogador_jekel.tscn`, nó `Heroi`, grupos `Ritmo` e `Músicas` |
| Ataques, vida e ultimate do gnomo | `cenas/jogador_pebe.tscn`, nó `Heroi`, grupos `Gnomo Maluco` e `Gnomo sozinho` |
| Tambor, sumiço, mini-Lázaros e volta do Lázaro (dano, vida, tempo, quantidade) | `cenas/jogador_lazaro.tscn`, nó `Heroi` |
| Lázaro chefe do modo PVE (vida, tamanho, quantos minis, de quanto em quanto tempo, dano) | `cenas/jogador_lazaro.tscn`, nó `Heroi`, grupo `Chefe (modo PVE)` |
| Funções do time, tempo de renascer e pausa entre as lutas do modo PVE | `TIME_CONTRA_CHEFE`, `RENASCER_CONTRA_CHEFE` e `PAUSA_ENTRE_LUTAS`, no início de `scripts/jogo.gd` |
| Tamanho do muro do Pebe | `MURO`, no início de `scripts/construcao.gd` |
| Mãos na sua tela | cena de cada herói, nós `MaoE` e `MaoD` |
| Tamanho dos times e funções (tank, dps, suporte) de cada um | `COMPOSICAO`, no início de `scripts/jogo.gd` |
| Regras do ponto e da carga (tamanho da zona, tempos, velocidade, paradas) | nó `Ponto` ou `Carga` dentro do mapa, no Inspetor |
| Onde cada time nasce | em 3 x 3 e 6 x 6: nós `BaseAzul` e `BaseLaranja` de `cenas/arena.tscn`; nos outros modos: nó `PontosDeNascimento` (z positivo = Azul, z negativo = Laranja) |
| Nome e explicação das habilidades no menu | `scripts/habilidades.gd` |
| Passiva de cada herói | nó `Heroi` da cena dele, grupo `Passiva` (Rebite: `espera_regenerar`; Pebe: `firmeza`; Gel não tem número) |
| Menu e textos da tela | `cenas/menu.tscn` e `cenas/hud.tscn` |
| Sons | pasta `sons/`: troque o `.wav` por outro com o mesmo nome. Qual som cada habilidade usa: lista `GOLPES`, em `scripts/sons.gd` |
| Caixinha de som do mapa | música: troque `sons/caixinha.mp3`; volume e alcance: `cenas/caixinha_som.tscn`, nó `Musica` (`Volume Db` e `Max Distance`); lugar: nó `CaixinhaDeSom` em `cenas/arena.tscn` |
| Tom vermelho dos inimigos | `tom` e `contorno`, no início de `materiais/inimigo.gdshader` |
| Fundo, logotipo e cartões dos modos no menu | pasta `imagens/menu/` (`fundo.jpg`, `painel.png`, `logo.png`, `brasa.png` e `modo_*.jpg`) |
| Fontes do menu | pasta `fontes/` (Metal Mania nos títulos, Caudex no resto; as duas têm licença livre) |
| Cores e botões do menu | `materiais/tema_menu.tres` e `materiais/fundo_menu.gdshader` |
| Retratos dos heróis no menu | pasta `imagens/herois/` (um `.png` quadrado por herói) |

## Controles

WASD anda, Espaço pula, clique ataca, **botão direito**, **E**, **F** e **Shift** usam as habilidades e **Q** usa a ultimate. Não existe corrida.

O dash fica no Shift (Mergold, Esfaki Ador e o salto do Rebite). O botão direito vale para Sebastião (soco-foguete), Rebite (rebitador), Esfaki Ador (bomba), Arc (esfera), Mergold (contra-golpe), Gel (adaga) e Lázaro (tambor). A ultimate do Lázaro é automática: com 100% de carga, ele volta na hora em que morre.

Para mudar uma tecla, abra a cena do herói, clique no nó `Heroi` e use o grupo `Teclas`. Não deixe duas habilidades na mesma tecla. Depois troque a tecla no texto do menu, em `scripts/habilidades.gd`.

## Escolta e elenco

Em uma partida com bots, escolha 3x3 ou 6x6 e Carga para jogar no Porto do Sol (`cenas/porto_sol.tscn`). Escolha Ponto para voltar à arena. A carga é um cofre que atravessa o porto por duas etapas.

São oito personagens por função. Os novos tanks são Rasvan, Sentinela Azul, Elloel Turi e Naarfin. Xhwel Vkyz, Nerumiel e Erulietta entram como DPS. Aleria Junesar, Golvan, Adratina e Petr Goyasho são suportes. Passe o mouse sobre as habilidades na seleção para consultar efeitos e comandos. Os 11 compartilham `scripts/herois/conjurador.gd` e cada kit fica no script do personagem.

Para testar os combos, acerte três disparos de Nerumiel e use o botão direito para detonar as marcas e recuperar o salto. Com Aleria, toque a terceira nota a até 7 m de um aliado ferido. Com Adratina, mire em um aliado e aperte E em até 3 s após o dano.

As trilhas das armas e os selos no chão ficam em `scripts/herois/efeitos_lendas.gd`. Os modelos usam as peças de `modelos/<id>/`, inclusive a arma exibida em primeira pessoa. Os IDs antigos foram mantidos para preservar as referências das cenas.

O contador de FPS aparece no canto superior direito. Após três amostras abaixo de 48 FPS, o jogo reduz o custo do cenário e a resolução 3D, primeiro para 80% e depois para 62% se a lentidão continuar. A resolução do HUD é preservada. Após 24 amostras acima de 58 FPS, recupera um nível de qualidade.

## Alwin em partidas locais

Ajuste o nó Heroi em `cenas/jogador_alwin.tscn`. A lógica está em `scripts/herois/alwin.gd`, os efeitos em `scripts/herois/luz_alwin.gd` e a aparência do orbe em `materiais/eclipse.gdshader`. Os números de dano e cura deste kit já incluem o ritmo desejado.

- **Esquerdo, Sifão** — segure para drenar os inimigos visíveis num cone à frente até 15 m. São 8 de dano e até 3 de recuperação por alvo a cada 0,2 s.
- **Direito, Véu vital** — mantenha a mira em um aliado ferido. Transfere 5 HP seus para curar até 10 a cada 0,5 s.
- **E, Cadeia de sangue** — segure e passe a mira por até dois aliados. Solte para fechar com um ou espere conectar o segundo. Por 8 s, o dano é reduzido em 15% e dividido entre os participantes. Morte ou distância superior a 20 m rompe o vínculo. Custos de HP são pagos diretamente.
- **Shift, Lança glacial** — causa 55 de dano na região do impacto, empurra e devolve 60% do dano efetivo.
- **Q, Eclipse** — com a ultimate pronta, segure para mirar e solte para atingir uma esfera de 7 m. O dano cresce até 300 por inimigo. Cada participante recupera 50% do dano total efetivo. Sozinho, paga 20 HP/s e carrega em 4 s. Em dupla, cada um paga 30 HP/s por cerca de 2,67 s. Em trio, 40 HP/s por 2 s. Continuar segurando após 100% continua drenando. O custo preserva 1 HP e chegar a esse limite com Alwin solta a esfera.
- **Primeira luz** — ao sofrer dano fatal, explode (45 de dano em 6 m) e vira um sol imortal por 7 s. Recarga de 240 s junto à vida. Use Espaço e Ctrl para subir e descer. M1 atravessa inimigos e M2 carrega uma bomba de luz até 1,2 s. E e Shift mantêm as funções. O Q carregado vira Supernova (300 em 11 m). As duas explosões solares atingem aliados. Se a transformação interromper o Eclipse, conserva a ultimate pronta. Ao terminar, mantém a vida restante.

## Modelos 3D

O arquivo `modelos/Fontes_Blender.zip` contém as peças editáveis de Alwin e do novo elenco. Extraia fora do projeto. Em `Indiganium.blend`, cada coleção corresponde ao ID de um personagem. Na coleção Raiz, exiba Besta, Peitoral, GarraE e GarraD para editar a transformação de Elloel e oculte a cabeça de elfo. O nó Espada fica na mão e controla a rotação do equipamento. O jogo carrega as malhas .res e anima as articulações por código.


O Alwin usa a cena `cenas/herois/alwin.tscn`, com malhas em `modelos/alwin/` e movimento da capa em `scripts/herois/modelo_alwin.gd`. As mãos e as gotas em primeira pessoa ficam em `cenas/jogador_alwin.tscn`. Para editar o visual, abra `Alwin-Eclipse.blend` no arquivo de fontes. Os objetos VistaE, VistaD e OrbeD ficam ocultos na cena de corpo inteiro. A cabeça e os ombros usam os pivôs ajustados na cena do Alwin. Os olhos e as sobrancelhas fazem parte de `Tronco_CabecaVisual.res`. A textura do rosto está incorporada ao Blender e o jogo lê `modelos/alwin/pele.png`.

- Coloque os arquivos na pasta `modelos/`. O formato ideal é `.glb`.
- Personagem: cerca de 1,8 m de altura, origem nos pés, olhando para -Z.
- Peças com nome começando em `Cor` recebem a cor do jogador, e em `Luz` brilham.
- Para trocar um herói por um `.glb` animado, coloque o arquivo em `modelos/` e peça ao Claude para ligar as animações.
- Sebastião usa `modelos/sebastiao.glb`, com o esqueleto e as animações do arquivo (`parado`, `andar` e `socao`). O ritmo delas está no nó principal de `cenas/herois/sebastiao.tscn`, no Inspetor. Os braços em primeira pessoa são os arquivos `modelos/sebastiao_braco_*.res`.
- Lázaro usa `modelos/lazaro.glb`. O arquivo só tem o esqueleto, então os movimentos são feitos em `scripts/herois/modelo_lazaro.gd`. Os mini-Lázaros usam a mesma cena, menor.
- Taehl usa `modelos/taehl.glb`, também só com esqueleto: os gestos de magia e a capa estão em `scripts/herois/modelo_taehl.gd`. O que Lázaro e Taehl têm em comum (andar, mirar, dançar) está em `scripts/herois/modelo_esqueleto.gd`. O modelo antigo do Taehl ficou guardado em `cenas/herois/taehl_antigo.tscn`.

## Jogar com amigos

Quem cria a partida é o host e usa a porta **7777 UDP**. Na mesma rede, os outros digitam o IP local que aparece no canto da tela do host.

No menu, **Formato** escolhe 1 x 1, 3 x 3 ou 6 x 6. Vale para bots e para partidas online. Em 3 x 3 e 6 x 6 você escolhe o time Azul ou Laranja; se ele já estiver cheio de pessoas, você entra no outro. Em times, os bots ocupam as vagas livres: quem entra toma o lugar de um bot, e quem sai é trocado por outro.

## Arena

É o mapa do jogo, em todos os modos. Em 3 x 3 e 6 x 6, o menu mostra **Objetivo**: Ponto ou Carga. Online, vale a escolha de quem criou a partida.

- Cada time nasce na galeria, no alto. Dá para descer pela escada ou pular a grade direto para a areia.
- O trajeto da carga é a curva do nó `Carga`.
- As rampas invisíveis em `Colisao/Rampas` deixam subir as escadas andando. As ligações em `Ligacoes` mostram essas escadas aos bots.
- Se trocar o `arena.glb` por uma versão com formato diferente, a colisão (`modelos/arena_colisao_*.res`) precisa ser refeita: peça ao Claude.

## Modos com objetivo (para outros mapas)

As regras ficam prontas em `cenas/objetivos/`. Em um mapa novo, só é preciso posicionar as peças:

- `base.tscn`: uma para cada time (`Lado` A ou B), com a frente virada para o campo. Já tem seis lugares para nascer.
- `ponto.tscn`: capturar o ponto. Coloque no meio do mapa.
- `carga.tscn`: levar a carga. Desenhe o trajeto na curva do nó `Carga`, da base A para a base B. Para trocar o carrinho, mude o que está dentro de `Carrinho/Visual`.

Um mapa pode ter os dois modos. Sem nenhum, a partida em times conta só os abates, como antes. Valem apenas em times, não em 1 x 1, no treino ou contra o Lázaro.

Para experimentar, abra `cenas/objetivos/testar_ponto.tscn` ou `testar_carga.tscn` e aperte **F6**. É uma pista vazia com bots, fora do menu.

## Contra o Lázaro (modo PVE)

No menu, **Jogar** > **Contra o Lázaro**. Quatro heróis enfrentam o Lázaro gigante, com bots nas vagas livres. **Com bots** é sozinho; em **Online**, os amigos usam **Entrar online**, como nas outras partidas. Ninguém pode escolher o Lázaro.

O chefe chama mini-Lázaros sem parar e levanta uma vez depois de cair. Quem morre volta em 8 segundos, mas, se os quatro estiverem caídos ao mesmo tempo, é derrota. Depois do fim, outra luta começa sozinha.

## Gerar o .exe

Projeto > Exportar > Windows > Exportar projeto. Na primeira vez, a Godot pede para baixar os modelos de exportação.
