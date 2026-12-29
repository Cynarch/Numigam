class_name Ritmo
extends RefCounted
## Velocidade geral das lutas. Mude aqui para deixar o jogo inteiro mais lento ou mais rápido.
## Vale em todos os modos, menos contra o Lázaro, que tem equilíbrio próprio.
## 1.0 = como era antes.

const DANO := 0.7            # menor = as lutas duram mais
const CURA := 0.8            # cura e roubo de vida; não muda os escudos
const VELOCIDADE := 0.85     # velocidade de andar
const RECARGAS := 1.2        # maior = habilidades demoram mais a voltar
const ULTIMATE := 0.85       # menor = a ultimate carrega mais devagar
const ESPERA_REGENERAR := 1.3  # tempo sem apanhar até a vida voltar sozinha
const REGENERACAO := 0.6     # rapidez com que a vida volta sozinha

const ACELERACAO_CHAO := 42.0  # menor = o corpo parece mais pesado ao arrancar e parar
const RENASCER_EM_TIMES := 7.0  # segundos, em times sem objetivo no mapa
