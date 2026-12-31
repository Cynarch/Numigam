# Numigam: guia para agentes de IA

Hero shooter em primeira pessoa, feito na **Godot 4.8** (GDScript, sem .NET, renderizador Compatibility), para jogar online com amigos. O dono é o **Hemil**.

Este arquivo guarda as regras, as decisões e as pendências que não dá para descobrir só lendo o código. **Leia também o `LEIA-ME.md`**: ele tem a tabela "quero mudar X, abra Y", os controles e as regras dos modos.

Escrito em 29/12/2026. Se o código disser outra coisa, confie no código e avise o Hemil.

## Como trabalhar com o Hemil

- Responda em **português**, em linguagem simples. Ele testa o jogo, fornece modelos 3D e faz ajustes básicos no editor. O agente faz código, cenas e testes.
- **Um pedido por vez.** Se vierem vários, faça o primeiro, pare, diga o que foi feito e o que falta, e espere a confirmação. Só junte pedidos se ele disser.
- Faça só o que foi pedido. Se tiver outra ideia, sugira em uma linha.
- Prefira o caminho que gasta menos créditos: mudanças pequenas e testes curtos.
- Ao concluir cada atualização solicitada, envie os commits do projeto à main de Cynarch/Numigam sem pedir nova confirmação, salvo orientação contrária do Hemil. Preserve alterações de terceiros.
- **Antes de gravar, veja o que mudou** (`git status` e `git diff`). Ele também edita pelo editor, e outra IA (Claude) trabalha neste projeto. Não sobrescreva o trabalho dos outros.
- Peça para ele salvar e fechar a cena na Godot antes de você editar um `.tscn` que esteja aberto.
- Gere o `.exe` só quando ele pedir.
- Toda novidade precisa funcionar **também em rede**, não só contra bots.
- Ao entregar, diga: o que mudou (com os arquivos), como testar, se é preciso recarregar o projeto na Godot e **o que não foi testado**.

## Não mexa sem pedido

- `sons/`: o Hemil troca os sons por conta própria.
- Visual do **Taehl**: ele disse "ficou aceitável, deixa assim".
- `config/custom_user_dir_name` em `project.godot`: continua "Hero Shooter" de propósito. Mudar apaga as configurações salvas dos jogadores.
- Chaves internas dos heróis: `ork` é o **Sebastião** e `faisca` é o **Esfaki Ador**. Os nomes na tela mudaram; as chaves não. Não renomeie.
- Peças antigas guardadas como reserva, fora do jogo: `cenas/mapa.tscn`, `cenas/herois/ork.tscn` e `cenas/herois/taehl_antigo.tscn`. Não coloque nada novo nelas.
- Arquivos `.uid` e `.import`: mantenha junto do arquivo a que pertencem. A pasta `.godot/` é gerada pela Godot; não edite.

## Como o projeto é organizado

| Parte | Onde |
|---|---|
| Partida, times, dano, mortes, bots, navegação e quase toda a rede | `scripts/jogo.gd` |
| Movimento, câmera, vida e estados de cada pessoa | `scripts/jogador.gd` |
| Lista de heróis, modo, formato, objetivo e opções salvas | `scripts/sessao.gd` |
| Base das habilidades, teclas e ultimate | `scripts/herois/heroi.gd` (cada herói estende em `scripts/herois/<chave>.gd`) |
| Efeitos dos poderes mais complexos | `scripts/poderes.gd` |
| Base do visual e das animações | `scripts/herois/modelo_heroi.gd` |
| Inteligência dos bots | `scripts/bot.gd` |
| Ritmo geral das lutas | `scripts/ritmo.gd` |
| Regras de ponto e carga | `scripts/objetivos/` e `cenas/objetivos/` |
| Mapa atual, usado em todos os modos | `cenas/arena.tscn` (modelo em `modelos/arena.glb`) |

Cada herói tem duas cenas: `cenas/jogador_<chave>.tscn` (jogador, mãos e números no nó `Heroi`) e `cenas/herois/<modelo>.tscn` (o corpo que os outros veem).

**Para criar um herói:** faça essas duas cenas e o script, inclua em `Sessao.HEROIS` e escreva os textos em `scripts/habilidades.gd`. Os cartões do menu já estão apertados com 13 heróis; com mais um ou dois, a tela precisa de outra solução.

### Rede

- **O host decide** vida, dano, mortes, placar, objetivos, bots e minis. Cada PC controla só o movimento do próprio jogador.
- O caminho normal é `solicitar_x` (no PC da pessoa), depois `pedir_x` (RPC para o host), depois `_processar_x` (no host) e `_mostrar_x` (RPC para todos). Siga esse padrão.
- O que é enviado sempre passa pelos nós `Sincronizador` (dono) e `SincronizadorHost` (host).
- Porta **7777 UDP**, até 12 pessoas. O host e os clientes precisam ter a mesma versão do jogo.

### Modelos `.glb`

- O Hemil quer colocar os modelos ele mesmo no editor e pedir **só as animações**. O método dele: em `cenas/herois/<modelo>.tscn`, esconder (não apagar) `Tronco`, `PernaE` e `PernaD` e pôr o `.glb` como filho da raiz, com o nome `Corpo`.
- **Priorize o esqueleto e as animações do arquivo.** Use movimentos genéricos só onde não houver conflito.
- `.glb` com animações: use `modelo_sebastiao.gd` como base. Só com esqueleto e os mesmos ossos do Lázaro: estenda `modelo_esqueleto.gd`, como faz `modelo_taehl.gd`.
- Personagem com cerca de 1,8 m, origem nos pés, olhando para -Z.
- Malhas com nome começando em `Cor` (até `Corpo`) recebem a cor do jogador; em `Luz`, brilham.

## Decisões do Hemil

- O jogo se chama **Numigam** e se inspira em **Indiganium**, um mundo que ele mesmo escreve. Não erre a raça dos personagens nem invente história. Na dúvida, peça a ele o trecho do guia.
- Formatos: **1x1, 3x3 e 6x6**. No 6x6, cada time tem 2 tanks, 2 DPS e 2 suportes. O 5x5 saiu.
- O jogo estava rápido demais e parecia *death match*. Por isso existem os objetivos e o `ritmo.gd`. Não volte a acelerar as lutas nem deixe os personagens amontoados.
- Não existe corrida. O dash fica, em geral, no **Shift**, e várias habilidades ficam no **botão direito**.
- As passivas são fracas de propósito, e nem todo herói tem habilidade de movimento.
- **Taehl e Alwin curam aliados.** Alwin sacrifica HP no Véu vital e no Eclipse. A cadeia divide dano recebido depois de reduzir 15%. As duas explosões solares atingem aliados por decisão do Hemil.
- Inimigos ficam levemente avermelhados.
- A caixinha de som com a música dele deve existir em qualquer mapa novo.
- Modo PVE: 4 heróis contra o Lázaro chefe, com mais vida e muitos mini-Lázaros. Nesse modo, ninguém joga de Lázaro.

### Os 24 heróis

- **Tanks:** Sebastião (ogro de pijama, soco-foguete reto), Rebite (troll), Pebe (golem com um gnomo no ombro, que sobrevive à queda e constrói outro) e Khirgakk (anão paladino de armadura dourada), Rasvan, Sentinela Azul, Elloel Turi e Naarfin.
- **DPS:** Esfaki Ador (goblin, com bomba detonada de longe), Arc Predonius (Logidis, feiticeiro de raio; a ultimate é uma espada roxa que o deixa corpo a corpo), Mergold (Lenqno, povo leonino, espadachim e pirata), Gel Azemn (Obstectis, elfo loiro de pele bem preta, ladino de luz) e Lázaro (invisível, mini-Lázaros e tambor; a ultimate é automática e o revive), Xhwel Vkyz, Nerumiel e Erulietta.
- **Suportes:** Taehl Indiganium (elfo), Jekel Fusion (orc músico, martelo no ritmo), Sillus (gnomo da gravidade) e Alwin (mago de sangue, cabelo vinho, olho esquerdo marcado e manto bordô), Aleria Junesar, Golvan, Adratina e Petr Goyasho.

### Escolhas do Claude que o Hemil ainda não aprovou

Podem mudar à vontade, se ele pedir:

- todos os números de `ritmo.gd`;
- os tempos do ponto e da carga;
- as habilidades e os números de Khirgakk, Alwin e Lázaro;
- os números do chefe do PVE;
- na arena: os lugares das bases, o trajeto da carga e as luzes.

## Pendências

- Conferir com Hemil os rostos, trajes e proporções dos 11 heróis. O visual interpreta descrições parciais de Indiganium. Petr é mais baixo e Elloel ganha uma forma alternativa durante a ultimate. As colisões continuam as mesmas.

- Testar o equilíbrio dos 11 heróis de Indiganium em partidas locais, em especial a cura da terceira nota, a janela de Adratina e as emboscadas de Xhwel. Os nomes internos dos arquivos e IDs anteriores foram preservados.

- Ajustar com Hemil o equilíbrio do Alwin de sangue e luz. Revisar principalmente a drenagem do Eclipse, o risco do fogo amigo e o retorno da forma solar. Validado em partida local na Godot 4.8. O kit executa a lógica no controlador local e não foi adaptado para clientes remotos. Hemil pediu que o multiplayer fique de fora por enquanto.

- Conferir o contraste das barras no Porto e na arena. Os dez blocos separados usam azul-petróleo e gelo para aliados, vinho e pêssego para adversários. Facetas de gelo e veios de brasa diferenciam os blocos cheios. O escudo mantém cor lisa.

- Conferir no Windows o FPS nas lutas de 6x6, a nitidez da escala automática, o HUD e a leitura das barras de aliados. A medição da nuvem usa renderização por software.
- Avaliar equilíbrio dos 11 novos heróis, rotas da IA na prorrogação e os flancos do Porto do Sol. Hemil pediu uma atualização integrada, testes locais na Godot 4.8 e envio ao GitHub. Deixar o multiplayer fora dos testes até novo pedido.

- Conferir no Windows a leitura do novo Alwin em combate e o custo de desenhar vários em 6x6. Os olhos e as pálpebras têm geometria própria. A textura mantém sardas e cicatrizes. Com as palmas para cima, os polegares devem ficar nas bordas externas da tela. O restante usa cor de vértice e as articulações do ModeloDuelista. Os valores das habilidades continuam iguais.

### 1. Desempenho da arena — confirmar no PC do Hemil

Após novas quedas no PC, ativamos Jolt Physics e antecipamos a preparação dos símbolos musicais na entrada da partida. Na Godot 4.8 sem renderização, 6x6 local com Alwin, 1.800 quadros e descarte dos 120 iniciais, a mediana do movimento de todos os personagens por quadro passou de 3,81 para 0,63 ms. O primeiro efeito de notas passou de 32 para cerca de 6 ms em teste isolado. Ainda há picos na entrada. Conferir no PC as lutas, escadas, saltos e empurrões porque a física é global. Testes locais por código confirmaram o efeito dos cinco golpes do Alwin e da passiva antes da troca de modelo.

Hemil ainda relatou quedas nas lutas após desligar MSAA. O HUD agora mostra FPS a cada meio segundo e reduz a escala 3D para 75% após quatro amostras abaixo de 40 FPS. Volta após 16 amostras acima de 57 FPS ou ao sair. A interface mantém a resolução original. Bots distribuem consultas de visão e evitam consultas desnecessárias. Faíscas reutilizam malhas e clarões usam menos triângulos. Na Godot 4.8 com llvmpipe em 1280 × 720, 6x6 parado, a mudança de escala isolada reduziu a média de 136 para 106 ms por quadro. Falta verificar as quedas durante lutas no PC do Hemil. O teste sem janela já indicava recursos em uso ao encerrar antes das mudanças e ainda requer investigação.

MSAA 4× desligado em `project.godot` para reduzir o tempo de renderização. Pode haver mais serrilhado. Medição local na Godot 4.8 estável, Compatibility, llvmpipe (software), 640 × 360, cena parada, duas amostras de 15 quadros por configuração. Tempos médios em ms por quadro, na ordem 4× / 2× / desligado:

- Treino — 93,5 / 94,9 / 57,4
- 1x1 com bot — 103,6 / 98,9 / 44,3
- 6x6 com bots — 153,8 / 164,7 / 66,4

Em 1280 × 720, 6x6 local com bots ativos, 12 quadros de aquecimento e 36 de medição com passo de simulação fixo de 1/60 s, o tempo por quadro caiu de 299,9 para 150,5 ms. Isso não prevê o FPS na GPU do Hemil.

O que se sabe pelos arquivos:

- A arena é leve em geometria: cerca de 28 mil triângulos em 17 malhas, 11 texturas de até 1024 px. No PC do Hemil, a textura conferida (`arena_atlas_pedra`) já está comprimida para a placa de vídeo.
- Tem 7 luzes `OmniLight3D` e 1 `DirectionalLight3D`, todas **sem sombra**. As malhas são grandes, então cada uma recebe várias luzes ao mesmo tempo.
- Os heróis pesam mais que o mapa. Os feitos na Godot têm de 79 a 156 `MeshInstance3D` cada um, e os `.glb` têm muitos triângulos: Taehl 107 mil, Lázaro 82 mil e Sebastião 48 mil. O 6x6 tem 12 deles.
- O tom vermelho (`material_overlay`, em `modelo_heroi.gd`) desenha cada peça dos inimigos mais uma vez.
- Cada bot recalcula o caminho a cada 0,35 s (`_seguir_caminho`, em `bot.gd`), numa malha de navegação fina (célula de 0,2 m), feita no início da partida.

Se ainda houver lentidão no PC, comparar treino e 6x6 no Profiler. Medir física, chamadas de desenho e luzes antes de mudar personagens, bots ou iluminação.

Cuidados: não simplifique as colisões da arena sem testar as escadas; o emblema do centro **precisa** de colisão, porque a areia tem um buraco embaixo dele; e as `NavigationLink3D` em `Ligacoes` são o que faz os bots usarem as escadas estreitas.

### 2. O segundo jogador fechou com erro em rede

Num teste em rede da arena, o programa do segundo jogador (cliente) fechou com erro no final. Um teste curto repetido não mostrou o problema, e **a causa não foi achada**. Se voltar a acontecer, guarde o texto do erro e anote o modo, o objetivo e se a partida estava terminando ou alguém saindo.

### 3. Falta testar

- Jogar entre **dois PCs de verdade**. O plano é usar Radmin VPN: o amigo digita o IP 26.x do host em "Entrar online". O IP que aparece na tela do host (`_ip_local()`, em `jogo.gd`) só procura redes 192.168. e 10., então **não mostra** o do Radmin.
- O Hemil ainda não confirmou: arena, ponto e carga, 6x6, ritmo novo, Khirgakk, Alwin, Lázaro, modo PVE, menu novo, passivas e teclas novas.

### 4. Falta fazer

- Ele quer mudar mais coisas nos suportes no futuro. Espere o pedido.

## Como testar

Use apenas a Godot 4.8. Por pedido do Hemil, pule os testes de multiplayer até ele pedir para retomá-los.

- Abra o projeto na Godot e aperte **F5**. Para os objetivos sem passar pelo menu, abra `cenas/objetivos/testar_ponto.tscn` ou `testar_carga.tscn` e aperte **F6**.
- Para ver erros de script sem abrir a janela, com o executável da Godot 4.8: `godot --headless --path . --import` e depois `godot --headless --path . --quit-after 300`.
- Para testar a rede em um PC só: **Depurar > Personalizar Instâncias de Execução**, com 2 instâncias. Uma cria a partida e a outra entra em `127.0.0.1`.
- Os testes automáticos do Claude não estão nesta pasta. Não procure por eles.

## Ao terminar uma tarefa

Atualize a seção **Pendências** deste arquivo e, se algo mudou de lugar, o `LEIA-ME.md`. Anote também as decisões novas do Hemil, para a próxima IA continuar de onde você parou.
