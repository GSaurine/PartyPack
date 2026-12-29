# Party Pack

Coletânea de party games de mesa em Flutter — um celular só, passando de mão em
mão, sem internet.

<!-- TODO: GIF do gameplay aqui. É a primeira coisa que alguém vê. -->

**[Jogar no navegador](#)** · <!-- TODO: link do GitHub Pages -->

---

## Os jogos

| Jogo | Como funciona | O que o código demonstra |
|---|---|---|
| **Quem sou eu** | Celular na testa, tela para a mesa. Inclinar para baixo acerta, para cima passa. | Acelerômetro com histerese, cronômetro, correção manual do gesto lido errado |
| **Bomba-relógio** | Um tema na tela, o celular passa de mão em mão. O pavio é sorteado e escondido: quem segurar quando estourar não pontua. | Duração secreta que só a tela conhece, `Timer` fora do engine, animação de tensão que não vaza o tempo restante |
| **Stop / Adedonha** | Sorteia letra e categorias, cronometra a rodada e conduz a conferência resposta por resposta. As folhas continuam no papel. | Conferência guiada (uma decisão por vez), pontuação 10/5/0 testada em tabela, sorteio sem repetição |
| **Wavelength** | Um espectro entre dois opostos esconde um alvo. Quem viu dá uma dica; a mesa posiciona um palpite só e todo mundo pontua junto. | Jogo cooperativo, tabela de pontos por distância como função pura, `SpectrumDial` reaproveitado em três telas |

**12 categorias de 50 cartas** para o Quem sou eu, **5 baralhos de temas**
para a Bomba-relógio, **2 listas de categorias** para o Stop e **45
espectros** para o Wavelength, todos em JSON nos assets.

## Arquitetura

```
party_pack/
├── pubspec.yaml                  # pub workspace (Dart 3.6+)
├── packages/
│   ├── core/                     # Dart puro — SEM dependência de Flutter
│   │   ├── models/               # Player, WordDeck, GameDescriptor
│   │   ├── random/               # Randomizer injetável
│   │   ├── sensors/              # TiltGate: acelerômetro -> gesto
│   │   ├── content/              # DeckRepository (interface)
│   │   └── games/
│   │       ├── heads_up/         # config, turn, state, engine
│   │       ├── bomb/             # config, round, state, engine, scoring
│   │       ├── stop/             # config, round, state, engine, scoring
│   │       └── wavelength/       # pair, config, round, state, engine, scoring
│   ├── providers/                # wiring Riverpod compartilhado, sem widgets
│   ├── ui_kit/                   # tema, HoldToReveal, CountdownRing,
│   │                             # BombPulse, SpectrumDial,
│   │                             # CenteredScrollView
│   ├── game_heads_up/            # telas do Quem sou eu + ponte com o sensor
│   ├── game_bomb/                # telas da Bomba-relógio
│   ├── game_stop/                # telas do Stop / Adedonha
│   └── game_wavelength/          # telas do Wavelength
└── apps/
    └── party_pack/               # shell: menu, rotas, roster, assets
        ├── android/              # plataforma (gerada por flutter create)
        └── integration_test/     # teste de ponta a ponta no aparelho
```

Quatro decisões que sustentam o resto:

**`core` não importa Flutter.** Toda regra de jogo — quem pontua, qual é o
próximo estado, o que conta como um gesto de inclinação — vive
em Dart puro e roda com `dart test`, sem emulador e sem `WidgetTester`. Se uma
regra precisar de um widget para ser testada, ela está no lugar errado.

**Aleatoriedade é injetada.** Nenhum ponto do `core` chama `Random()`
diretamente; tudo passa por `Randomizer`. Os testes injetam uma semente fixa, e
"sortear o pavio da bomba" vira uma asserção determinística.

**O estado do jogo é uma `sealed class`.** O `switch` que mapeia estado para
tela é exaustivo em tempo de compilação: criar um estado novo no `core` quebra o
build até ele ganhar uma tela. Estado sem tela é erro de compilação, não bug em
produção.

**Jogos não conhecem o shell.** Cada pacote de jogo recebe a lista de jogadores
e um callback de saída; não importa `go_router`, não lê `SharedPreferences` e não
sabe de onde vêm os baralhos — só pede a um `DeckRepository`.

### O fluxo da Bomba-relógio

```
Ready ──startRound──► Playing ──pass──► Playing  (troca de mão)
Playing ──explode──► Exploded
Exploded ──nextRound──► Ready | GameOver
```

| Situação | Pontos |
|---|---|
| Estava com o celular quando estourou | +0 |
| Escapou da rodada | +1 |

O pavio é sorteado dentro da faixa configurada e **nunca** aparece na tela: a
duração só existe dentro do estado, e a tela a usa para armar um `Timer`.

### O fluxo do Quem sou eu

```
Ready ──beginTurn──► Playing ──tempo esgotado ou fila vazia──► TurnReview
TurnReview ──nextTurn──► Ready | GameOver
```

O detalhe interessante está em `TiltGate`, no `core`. Sem histerese, um único
movimento do braço cruza o limiar dezenas de vezes e a pessoa "acerta" a mesma
carta vinte vezes. A trava só rearma quando o aparelho volta perto da
horizontal — que é exatamente o que a pessoa faz ao recolocar o celular na
testa. O acelerômetro entra apenas como uma sequência de números:

```dart
final degrees = tiltDegreesFromAcceleration(x: e.x, y: e.y, z: e.z);
final gesture = gate.update(degrees);   // TiltGesture.down | up | null
```

Isso deixa a parte difícil testável sem sensor, sem plugin e sem aparelho — e é
por isso que `tilt_gate_test.dart` consegue afirmar coisas como "um único
movimento não dispara duas vezes".

O sensor também erra: um tranco ao baixar o celular vira um falso "acertei". Por
isso a tela de revisão do turno deixa corrigir qualquer carta antes de fechar a
pontuação — sem isso, a mesa para de confiar no placar.

## Conteúdo

As palavras ficam em JSON nos assets, nunca hardcoded em Dart:

```
apps/party_pack/assets/decks/<locale>/<gameId>/index.json
apps/party_pack/assets/decks/<locale>/<gameId>/animais.json
```

Cada deck declara seu `locale`, o que já deixa a i18n encaminhada, e seu
`gameId`, porque conteúdo não é intercambiável entre jogos: a Bomba precisa de
temas amplos, o Quem sou eu de nomes próprios reconhecíveis e o Wavelength de
pares de opostos.

Adicionar uma categoria: criar o `.json` e acrescentar o nome do arquivo no
`index.json` da pasta. Nenhum código muda.

## Rodando

Requer Flutter 3.27 ou mais recente (pub workspaces precisam de Dart 3.6+).

```bash
flutter pub get                        # resolve o workspace inteiro
flutter run           -d chrome        # ou o device que preferir

cd packages/core && dart test          # lógica de jogo, sem Flutter
flutter test                           # widget tests
flutter analyze
```

O Quem sou eu usa o acelerômetro no Android e no iOS. No navegador e no desktop
ele cai automaticamente para toques na tela — metade direita acerta, metade
esquerda passa — então a versão web continua jogável.

## Adicionando um jogo

1. `packages/game_<nome>/` com um `GameDescriptor` exportado.
2. As regras vão em `packages/core/lib/src/games/<nome>/`, com testes.
3. Uma linha em `apps/party_pack/lib/src/game_registry.dart` e uma rota em
   `router.dart`.
4. Os baralhos em `assets/decks/pt_BR/<nome>/`.

O menu se monta a partir do catálogo — nenhuma tela existente é editada.

## Roadmap

- [x] Monorepo, `core`, `ui_kit`, menu, roster persistente
- [x] Quem sou eu com acelerômetro e 600 cartas
- [ ] GIF e deploy web no GitHub Pages
- [x] Bomba-relógio completa, com pavio escondido
- [x] Stop/Adedonha, com conferência guiada
- [x] Wavelength cooperativo, com espectro e alvo escondido
- [ ] i18n pt-BR / en
- [ ] Multiplayer em rede local (`nearby_connections`)
