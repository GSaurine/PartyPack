# Todo — Próximos 3 jogos (pass-and-play, sem rede)

> **Nota (22/09/2026):** o jogo do **Impostor** foi removido do projeto a
> pedido do autor. As menções a ele neste documento são históricas — ele
> servia de referência de padrão quando os outros jogos foram escritos.

Plano de implementação para **Bomba-relógio**, **Stop/Adedonha** e **Wavelength**,
seguindo exatamente os padrões já estabelecidos pelo Impostor e pelo Quem sou eu:
`core` sem Flutter, engine sem estado (recebe `State`, devolve `State`), aleatoriedade
sempre via `Randomizer`, `sealed class` para a máquina de estados, conteúdo em JSON
nos assets, um pacote `game_<nome>` por jogo com `GameDescriptor` próprio.

Escopo travado: **só pass-and-play, um celular só, sem rede**. Nada de
`nearby_connections`, sockets ou sincronização entre aparelhos nesta fase — isso
continua no roadmap, mas fora deste plano.

Ordem sugerida de execução (motivo em cada seção): **1) Bomba-relógio → 2)
Stop/Adedonha → 3) Wavelength**. Fazer um jogo por vez, com testes e `flutter
analyze` limpos antes de começar o próximo — é a mesma lição do
`party-pack-flutter-planejamento.md`: um jogo terminado vale mais que três pela
metade.

---

## 0. Preparação comum aos três

- [x] `pubspec.yaml` (raiz): acrescentar ao `workspace:` as três linhas
      `packages/game_bomb`, `packages/game_stop`, `packages/game_wavelength`.
- [x] `apps/party_pack/pubspec.yaml`: acrescentar as três dependências de path
      (`game_bomb`, `game_stop`, `game_wavelength`) e os três diretórios de
      assets (`assets/decks/pt_BR/bomb/`, `assets/decks/pt_BR/stop/`,
      `assets/decks/pt_BR/wavelength/`).
- [x] `packages/ui_kit/lib/src/theme/game_icons.dart`: **nada a fazer** — os ids
      `bomb`, `stop` e `wavelength` já estão mapeados (`local_fire_department`,
      `abc`, `tune`). Só conferir se ainda fazem sentido quando as telas
      existirem.
- [x] `.github/workflows/ci.yml`: nenhuma mudança estrutural necessária — o job
      já roda `flutter analyze`, `flutter test` e `dart test` na raiz/`core` de
      forma genérica, então os pacotes novos entram automaticamente assim que
      estiverem no workspace.
- [x] Decidir e documentar (neste arquivo mesmo, ao lado de cada jogo) as
      constantes de regra antes de codar — evita ficar ajustando número mágico
      no meio da implementação.

---

## 1. Bomba-relógio (`game_bomb`)

### Regra do jogo

Celular passa de mão em mão. Uma categoria fica visível o tempo todo; cada
jogador fala uma palavra da categoria antes de passar. Um pavio (duração)
sorteado e **escondido** decide quando a bomba explode — quem estiver segurando
o celular na hora perde a rodada; todos os outros pontuam.

```
BombReady --startRound--> BombPlaying --pass--> BombPlaying (troca de mão)
BombPlaying --explode--> BombExploded --nextRound--> BombReady | BombGameOver
```

Pontuação: quem segurava quando explodiu fica com **+0**; todos os demais
ganham **+1**. Simples e cooperativo o bastante para não precisar de placar
negativo.

### `core`: `packages/core/lib/src/games/bomb/`

- [x] `bomb_config.dart`
  - `BombConfig({players, deckId, fuseMin = 20s, fuseMax = 70s, roundsToPlay = 5})`
  - `BombConfigError`: `tooFewPlayers` (mínimo **3**), `duplicatePlayerIds`,
    `emptyPlayerName`, `invalidFuseRange` (`fuseMin < 10s` ou
    `fuseMin >= fuseMax`), `invalidRoundCount` (`< 1`).
  - `BombConfigException` no mesmo formato de `ImpostorConfigException`.
- [x] `bomb_round.dart`
  - `BombRound {index, category, fuseDuration, holderOrder /* List<String> ids, ordem fixa da mesa */}`.
- [x] `bomb_state.dart` (`sealed class BombState`, mesmo cabeçalho ASCII do
      diagrama acima nos doc comments)
  - `BombReady` — mostra a categoria e quem começa segurando.
  - `BombPlaying` — `holderIndex` corrente; `currentHolder` getter.
  - `BombExploded` — `holderId` que estourou + `RoundResult`-like com os
    pontos já calculados (mas ainda não aplicados — ver engine).
  - `BombGameOver` — reaproveita `standings()` de `player.dart`.
- [x] `bomb_scoring.dart`
  - `BombScoring.survivorPoints = 1`; `pointsFor(players, holderId)` devolve o
    mapa de pontos (todo mundo menos o `holderId`).
- [x] `bomb_engine.dart`
  - `start(config, deck)` → `BombReady` (sorteia categoria e primeiro
    segurador).
  - `startRound(BombReady)` → `BombPlaying` (sorteia `fuseDuration` dentro de
    `[fuseMin, fuseMax]` via `Randomizer.nextInt`; **a duração nunca aparece em
    nenhum getter público além do estado interno** — a tela lê para armar o
    `Timer`, mas não deve exibi-la).
  - `pass(BombPlaying)` → `BombPlaying` com `holderIndex + 1 % players.length`.
  - `explode(BombPlaying)` → `BombExploded` já com os pontos aplicados aos
    `players` (mesmo padrão do `castVote` do Impostor, que aplica pontos ao
    fechar a rodada).
  - `nextRound(BombExploded, deck)` → `BombReady` (próxima categoria, primeiro
    segurador = próximo jogador depois de quem estourou) ou `BombGameOver`
    quando `roundIndex + 1 >= roundsToPlay`.

### Testes (`packages/core/test/`)

- [x] `bomb_config_test.dart` — cada `BombConfigError` isolado + config válida.
- [x] `bomb_engine_test.dart`
  - fila de segurador dá a volta corretamente em `pass`;
  - `fuseDuration` sorteado sempre cai dentro de `[fuseMin, fuseMax]` (rodar
    com `Randomizer` seedado várias vezes);
  - `explode` aplica +1 a todos menos o segurador;
  - `nextRound` avança rodada e começa com o jogador seguinte ao que
    explodiu, e vira `BombGameOver` na última rodada.

### Conteúdo: `assets/decks/pt_BR/bomb/`

> **Decidido na implementação:** `words` guarda **temas de rodada**
> ("Animais que voam", "Coisas que tem na cozinha"), não palavras-resposta.
> É o que faz `BombRound.category` ser sorteável por rodada como o plano
> pede, e é a mesma decisão de reaproveitar `words` com outro significado que
> o Stop e o Wavelength usam. Cada arquivo continua sendo um baralho temático
> (`animais.json`, `comidas.json`, ...), com 25 temas cada.

- [x] `index.json` + 4–5 categorias (`animais.json`, `comidas.json`,
      `objetos_de_casa.json`, `profissoes.json`, `esportes.json`) com
      `gameId: "bomb"`. Pode reaproveitar as mesmas ~25–30 palavras por
      categoria já usadas no Impostor (servem só como inspiração visível na
      tela, não são validadas contra o que a mesa fala em voz alta).

### Pacote de UI: `packages/game_bomb/`

- [x] `pubspec.yaml` igual ao de `game_impostor` (troca só `name` e
      `description`).
- [x] `lib/game_bomb.dart` — exports públicos.
- [x] `lib/src/bomb_descriptor.dart`
      `id: 'bomb'`, `title: 'Bomba-relógio'`,
      `tagline: 'A bomba passa de mão em mão. Ninguém sabe quando estoura.'`,
      `route: '/games/bomb'`, `iconId: 'bomb'`, `minPlayers: 3`, `maxPlayers: 12`.
- [x] `lib/src/bomb_providers.dart` — `bombEngineProvider`, `bombDecksProvider`,
      `BombController extends Notifier<BombState?>` espelhando exatamente o
      `ImpostorController` (`start`, `startRound`, `pass`, `explode`,
      `nextRound`, `playAgain`, `reset`).
- [x] `lib/src/bomb_game_page.dart` — recebe `roster` + `onExit`, faz o
      `switch` exaustivo sobre `BombState?`.
- [x] `lib/src/screens/bomb_setup_screen.dart` — escolha de categoria,
      `roundsToPlay`, faixa do pavio (dois sliders ou um `RangeSlider`).
- [x] `lib/src/screens/bomb_ready_screen.dart`.
- [x] `lib/src/screens/bomb_playing_screen.dart` — categoria grande, indicador
      visual de tensão crescente (**sem número de tempo restante** — é
      justamente o ponto do jogo), botão grande "Passar", `Timer` local que
      chama `explode()` ao fim do `fuseDuration` lido do estado.
- [x] `lib/src/screens/bomb_exploded_screen.dart` — "💥 X segurava!" + quem
      pontuou.
- [x] `lib/src/screens/bomb_game_over_screen.dart` — mesmo layout do
      `impostor_game_over_screen.dart`.
- [x] (opcional, polimento) `packages/ui_kit/lib/src/widgets/bomb_pulse.dart` —
      um `CustomPaint` simples que pulsa mais rápido conforme o tempo decorrido
      cresce, sem nunca expor a duração total. Só vale a pena se o botão +
      texto da categoria ficarem visualmente pobres sozinhos.

### Wiring

- [x] `apps/party_pack/lib/src/game_registry.dart` — acrescentar
      `bombDescriptor` à `gameCatalog`.
- [x] `apps/party_pack/lib/src/router.dart` — rota `bombDescriptor.route` +
      `_BombRoute`.
- [x] `packages/core/lib/party_pack_core.dart` — exportar os arquivos novos de
      `games/bomb/`.
- [x] `packages/ui_kit/lib/party_pack_ui.dart` — exportar `bomb_pulse.dart` se
      criado.

### Testes de UI (`packages/game_bomb/test/`)

- [x] `bomb_controller_test.dart` (espelha `impostor_controller_test.dart`).
- [x] `bomb_game_page_test.dart` (espelha `impostor_game_page_test.dart`).

---

## 2. Stop / Adedonha (`game_stop`)

### Regra do jogo

Sorteia uma letra e N categorias. Cronômetro compartilhado roda enquanto a
mesa preenche as respostas **fora do app** (papel, ou de cabeça); qualquer um
pode apertar "Parou!" antes do tempo acabar. Depois, o app conduz a
conferência: categoria por categoria, jogador por jogador, alguém marca se a
resposta foi válida e única, válida e repetida, ou inválida/em branco —
exatamente o mesmo padrão de "passa o celular e registra uma decisão por vez"
que o `ImpostorVoting` já usa para votos.

```
StopReady --startRound--> StopPlaying --callStop | tempo esgota--> StopTallying
StopTallying --judgeAnswer (repete p/ cada jogador de cada categoria)--> StopTallying
StopTallying --(última resposta)--> StopRoundResult
StopRoundResult --nextRound--> StopReady | StopGameOver
```

Pontuação por resposta: **10** (válida e única), **5** (válida e repetida),
**0** (inválida ou em branco). Some por categoria e aplique no fim da rodada —
mesmo princípio do Impostor: apurar e aplicar pontos são passos separados,
testáveis isoladamente.

### `core`: `packages/core/lib/src/games/stop/`

- [x] `stop_config.dart`
  - `StopConfig({players, deckId, categoriesPerRound = 5, roundDuration = 90s, roundsToPlay = 4, uniqueAnswerPoints = 10, duplicateAnswerPoints = 5})`.
  - `StopConfigError`: `tooFewPlayers` (mínimo **2** — sozinho ainda dá pra
    treinar, sem "repetida" fazer sentido), `duplicatePlayerIds`,
    `emptyPlayerName`, `invalidCategoriesPerRound` (`< 1`), `roundTooShort`
    (`< 30s`), `invalidRoundCount`.
- [x] `stop_round.dart`
  - `AnswerStatus { valid, duplicate, invalid }`.
  - `StopRound {index, letter, categories: List<String>, judgments: Map<String /*categoria*/, Map<String /*playerId*/, AnswerStatus>>, result}`.
  - Helper `isFullyJudged` (todas categorias × todos jogadores têm veredito).
- [x] `stop_scoring.dart`
  - `StopScoring.pointsFor(StopRound round, StopConfig config)` — soma por
    jogador em todas as categorias e devolve o mapa de pontos da rodada.
- [x] `stop_state.dart` (`sealed class StopState`)
  - `StopReady` — mostra "próxima letra" ainda oculta ou já revelada (decisão
    de UX: pode revelar direto, não precisa de hold-to-reveal aqui, a letra
    não é segredo de ninguém).
  - `StopPlaying` — `letter`, `categories`, `roundDuration` (esse, ao
    contrário do pavio da bomba, **é visível** — reaproveita o
    `CountdownRing` do `ui_kit` direto).
  - `StopTallying` — `currentCategoryIndex`, `currentPlayerIndex`.
  - `StopRoundResult` — pontos da rodada por categoria e por jogador.
  - `StopGameOver`.
- [x] `stop_engine.dart`
  - Letras e categorias usadas não se repetem na mesma partida — mesmo truque
    de `usedWords` do `HeadsUpEngine` (`Set<String> usedLetters`,
    `Set<String> usedCategories`, reciclando quando o pool esgota).
  - `static const excludedLetters = {'K', 'W', 'Y'}` (ajustável depois; letras
    raras demais para o pt-BR).
  - `start(config, deck)` → `StopReady` (sorteia 1ª letra + N categorias do
    `deck.words`, que aqui **são nomes de categoria**, não palavras-resposta).
  - `startRound(StopReady)` → `StopPlaying`.
  - `callStop(StopPlaying)` / `timeUp(StopPlaying)` → ambos levam a
    `StopTallying` no category 0 / player 0 (mesma transição, dois gatilhos).
  - `judge(StopTallying, {required String playerId, required AnswerStatus status})`
    — valida que é a vez do `playerId` certo (igual ao `castVote`), registra o
    veredito, avança para o próximo jogador ou próxima categoria; ao fechar a
    última categoria, calcula `StopScoring.pointsFor` e aplica via
    `applyPointsTo`, devolvendo `StopRoundResult`.
  - `nextRound(StopRoundResult, deck)` → `StopReady` ou `StopGameOver`.

### Testes (`packages/core/test/`)

- [x] `stop_config_test.dart`.
- [x] `stop_round_test.dart` — sorteio de letra/categorias sem repetição até
      esgotar o pool, com `Randomizer` seedado.
- [x] `stop_scoring_test.dart` — tabela de casos (`valid`/`duplicate`/`invalid`
      combinados) → pontos esperados.
- [x] `stop_engine_test.dart` — fluxo completo `start → startRound → callStop
      → judge (todas as combinações) → StopRoundResult → nextRound →
      StopGameOver`; erro ao julgar fora de ordem (mesmo espírito do teste
      "não é a vez desse jogador" do Impostor).

### Conteúdo: `assets/decks/pt_BR/stop/`

- [x] `index.json` + `classico.json` (25 categorias) e `infantil.json`
      (20 categorias) (`gameId: "stop"`, `words:` uma lista de
      **nomes de categoria**, por ex. `Nome`, `Animal`, `Cor`, `Fruta`,
      `Objeto`, `Profissão`, `País`, `Comida`, `Marca`, `Filme/Série`) — sim,
      o mesmo campo `words` do `WordDeck` é reaproveitado com um significado
      diferente aqui (categorias, não respostas); nenhuma mudança no modelo
      `core` é necessária.
- [x] (opcional) `infantil.json` com categorias mais fáceis para crianças.

### Pacote de UI: `packages/game_stop/`

- [x] `pubspec.yaml`, `lib/game_stop.dart` iguais em estrutura aos de
      `game_impostor`.
- [x] `lib/src/stop_descriptor.dart` — `id: 'stop'`,
      `title: 'Stop / Adedonha'`,
      `tagline: 'Sorteia a letra. Corre contra o tempo.'`,
      `route: '/games/stop'`, `iconId: 'stop'`, `minPlayers: 2`,
      `maxPlayers: 12`.
- [x] `lib/src/stop_providers.dart` + `StopController` (`start`, `startRound`,
      `callStop`, `timeUp`, `judge`, `nextRound`, `playAgain`, `reset`).
- [x] `lib/src/stop_game_page.dart`.
- [x] `lib/src/screens/stop_setup_screen.dart`.
- [x] `lib/src/screens/stop_ready_screen.dart`.
- [x] `lib/src/screens/stop_playing_screen.dart` — letra grande + lista de
      categorias + `CountdownRing` (reaproveitado de `ui_kit`, sem widget
      novo) + botão "Parou!".
- [x] `lib/src/screens/stop_tallying_screen.dart` — categoria corrente em
      destaque, avatar do jogador corrente (`PlayerAvatar`, reaproveitado) e
      três botões (`PartyButton` com `tone` diferente cada: válida / repetida
      / inválida).
- [x] `lib/src/screens/stop_round_result_screen.dart` — tabela categoria ×
      jogador com os pontos da rodada.
- [x] `lib/src/screens/stop_game_over_screen.dart`.

### Wiring

- [x] `game_registry.dart`, `router.dart`, export em `party_pack_core.dart`
      (mesmos três pontos do jogo anterior).

### Testes de UI (`packages/game_stop/test/`)

- [x] `stop_controller_test.dart`, `stop_game_page_test.dart`.

---

## 3. Wavelength (`game_wavelength`)

### Regra do jogo

Um espectro entre dois conceitos opostos (ex.: "Frio ⟷ Quente") esconde um
alvo sorteado. Quem está com o celular segura e vê o alvo só enquanto o dedo
estiver na tela — reaproveita o `HoldToReveal` do `ui_kit` tal e qual o
Impostor usa para o papel secreto — dá a dica em voz alta, esconde e passa. A
mesa então posiciona um único palpite coletivo num controle deslizante; ao
confirmar, o app revela o alvo e pontua pela proximidade.

```
WavelengthDealing --reveal--> WavelengthRevealing --conceal--> WavelengthGuessing
WavelengthGuessing --submitGuess--> WavelengthRoundResult
WavelengthRoundResult --nextRound--> WavelengthDealing | WavelengthGameOver
```

Pontuação por distância `d = (target - guess).abs()` numa escala 0–100,
aplicada a **todos os jogadores** (é cooperativo — a mesa inteira ganha ou
perde junto):

| Distância | Pontos |
|---|---|
| ≤ 3 | 4 (bullseye) |
| ≤ 6 | 3 |
| ≤ 12 | 2 |
| ≤ 20 | 1 |
| > 20 | 0 |

Bullseye exato (`d == 0`) dá **+1 extra só para quem deu a dica** — mesmo
padrão do "chute de consolação" do Impostor: bônus isolado, fácil de testar
separado da pontuação principal.

### Conteúdo sem mudar o `core` existente

`WordDeck.words` passa a guardar pares `"Esquerda;Direita"` (ex.:
`"Frio;Quente"`) só para este jogo — nenhuma mudança em `WordDeck` ou
`DeckRepository`; o parsing do par vive inteiramente dentro do pacote do
jogo. Mesma decisão de reaproveitamento já usada no Stop (categorias no lugar
de palavras).

### `core`: `packages/core/lib/src/games/wavelength/`

- [x] `wavelength_config.dart`
  - `WavelengthConfig({players, deckId, roundsToPlay = 6})`.
  - `WavelengthConfigError`: `tooFewPlayers` (mínimo **2**),
    `duplicatePlayerIds`, `emptyPlayerName`, `invalidRoundCount`.
- [x] `spectrum_pair.dart`
  - `SpectrumPair {left, right}` + `SpectrumPair.parse(String raw)` que
    espera exatamente um `;` e dois lados não vazios, lançando
    `FormatException` caso contrário (testável isoladamente, sem precisar de
    `WordDeck` nem de `Randomizer`).
- [x] `wavelength_round.dart`
  - `WavelengthRound {index, pair: SpectrumPair, target: int /* 0–100 */, clueGiverId, guess: int?}`.
- [x] `wavelength_scoring.dart`
  - `WavelengthScoring.pointsForDistance(int distance)` — implementa a tabela
    acima como função pura.
  - `WavelengthScoring.bullseyeBonus = 1`.
- [x] `wavelength_state.dart` (`sealed class WavelengthState`)
  - `WavelengthDealing` — `clueGiverId` visível, alvo ainda não.
  - `WavelengthRevealing` — só existe enquanto o dedo está na tela (mesmo
    papel do `ImpostorRevealing`).
  - `WavelengthGuessing` — pares (`pair.left`, `pair.right`) visíveis, alvo
    não.
  - `WavelengthRoundResult` — alvo, palpite, distância, pontos.
  - `WavelengthGameOver`.
- [x] `wavelength_engine.dart`
  - `start(config, deck)` → `WavelengthDealing` (sorteia par sem repetir na
    partida — `usedPairs` igual ao `usedWords` do Heads Up — e `target =
    5 + Randomizer.nextInt(91)`, ou seja, 5–95, evitando extremos
    inutilizáveis).
  - `reveal(WavelengthDealing)` → `WavelengthRevealing`.
  - `conceal(WavelengthRevealing)` → `WavelengthGuessing`.
  - `submitGuess(WavelengthGuessing, int guess)` → calcula `distance`, os
    pontos (tabela + bônus de bullseye pro `clueGiverId`), aplica via
    `applyPointsTo` e devolve `WavelengthRoundResult`.
  - `nextRound(WavelengthRoundResult, deck)` → `WavelengthDealing` com
    `clueGiverId = players[(roundIndex + 1) % players.length].id` ou
    `WavelengthGameOver` na última rodada.

### Testes (`packages/core/test/`)

- [x] `spectrum_pair_test.dart` — parsing válido, `;` faltando, lado vazio,
      `;` duplicado.
- [x] `wavelength_config_test.dart`.
- [x] `wavelength_scoring_test.dart` — tabela de distância → pontos,
      incluindo os limites exatos (3, 6, 12, 20) e o bônus de bullseye.
- [x] `wavelength_engine_test.dart` — fluxo completo, alvo sempre em [5, 95]
      com seed fixa, rotação do `clueGiverId` ao longo das rodadas, pontos
      aplicados a todos os jogadores.

### Conteúdo: `assets/decks/pt_BR/wavelength/`

- [x] `index.json` + `classico.json` (25 pares) e `polemico.json`
      (20 pares) (`gameId: "wavelength"`, `words:` ~20–30
      pares no formato `"Esquerda;Direita"` — ex. `Frio;Quente`,
      `Feio;Bonito`, `Barato;Caro`, `Inútil;Essencial`, `Chato;Divertido`,
      `Comum;Raro`, `Seguro;Perigoso`, `Simples;Complexo`, `Cedo;Tarde`,
      `Silencioso;Barulhento`).

### Pacote de UI: `packages/game_wavelength/`

- [x] `pubspec.yaml`, `lib/game_wavelength.dart`.
- [x] `lib/src/wavelength_descriptor.dart` — `id: 'wavelength'`,
      `title: 'Wavelength'`,
      `tagline: 'Uma escala escondida. Um palpite pra mesa toda.'`,
      `route: '/games/wavelength'`, `iconId: 'wavelength'`, `minPlayers: 2`,
      `maxPlayers: 12`.
- [x] `lib/src/wavelength_providers.dart` + `WavelengthController` (`start`,
      `reveal`, `conceal`, `submitGuess`, `nextRound`, `playAgain`, `reset`).
- [x] `lib/src/wavelength_game_page.dart`.
- [x] `lib/src/screens/wavelength_setup_screen.dart`.
- [x] `lib/src/screens/wavelength_dealing_screen.dart` — "Passe para {clue
      giver}."
- [x] `lib/src/screens/wavelength_revealing_screen.dart` — usa `HoldToReveal`
      (`hidden`: só os rótulos do espectro; `revealed`: espectro + marcador do
      alvo via `SpectrumDial`, ver abaixo).
- [x] `lib/src/screens/wavelength_guessing_screen.dart` — `SpectrumDial` em
      modo interativo (arrasta o marcador de palpite), sem alvo visível.
- [x] `lib/src/screens/wavelength_round_result_screen.dart` — `SpectrumDial`
      mostrando alvo **e** palpite lado a lado + pontos ganhos.
- [x] `lib/src/screens/wavelength_game_over_screen.dart`.

### Novo widget `ui_kit`

- [x] `packages/ui_kit/lib/src/widgets/spectrum_dial.dart` — `CustomPaint` de
      uma barra horizontal com rótulo em cada ponta; parâmetros opcionais
      `target` (0–100, marcador fixo) e `guess` (0–100, arrastável quando
      `onGuessChanged` é passado). Reaproveitado nas três telas do Wavelength
      acima — é o único widget novo desta leva de três jogos.
- [x] Exportar em `packages/ui_kit/lib/party_pack_ui.dart`.

### Wiring

- [x] `game_registry.dart`, `router.dart`, export em `party_pack_core.dart`.

### Testes de UI (`packages/game_wavelength/test/`)

- [x] `wavelength_controller_test.dart`, `wavelength_game_page_test.dart`.

---

## Checklist de verificação (repetir a cada jogo terminado)

Estado após os três jogos (Bomba-relógio, Stop e Wavelength):

- [x] `cd packages/core && dart test` — 175 testes, sem Flutter.
- [x] `flutter test` em cada pacote (a raiz não tem `test/`, então os pacotes
      rodam um a um): app 9, impostor 7, quem sou eu 10, bomba 8, stop 10,
      wavelength 9.
- [x] `flutter analyze` — nenhum aviso nos arquivos novos. Sobram 3 `info`
      anteriores a esta leva: `onReorder` deprecado em `players_screen.dart`,
      ordem de imports em `apps/party_pack/test/widget_test.dart` e um import
      `dart:ui` desnecessário em `countdown_ring.dart`.
- [x] `dart format` limpo nos arquivos novos. **Atenção:** rodar na raiz
      reformata 19 arquivos antigos — o repositório foi formatado com um SDK
      mais velho que o instalado aqui (Dart 3.12). Vale uma passada de
      formatação em commit separado antes de confiar no passo de format da CI.
- [x] Rodado **no aparelho** (Galaxy A16, Android 16): `flutter create .
      --platforms=android` gerou a plataforma e
      `apps/party_pack/integration_test/on_device_test.dart` percorre os três
      jogos novos com os assets de verdade, em retrato **e** em paisagem.
      12 testes verdes. O APK release está instalado no celular.
  - Achado e corrigido: a conferência do Stop estourava 222px em paisagem
    (rodapé de 3 botões + corpo em `Column` deixavam 66px de altura útil).
    Nasceu daí o `CenteredScrollView` do `ui_kit`, agora usado também na
    Bomba (ready) e no Wavelength (dealing, guessing, revealing), e o
    `BombPulse` passou a encolher junto com o espaço disponível.
  - A tela de revelação do **Impostor** estourava 38px em paisagem pelo mesmo
    motivo; em vez de corrigir, o jogo foi removido do projeto a pedido do
    autor (22/09/2026).
- [x] Cada jogo aparece no menu com o ícone certo e a faixa de jogadores
      bloqueia a mesa fora do intervalo — coberto por
      `apps/party_pack/test/widget_test.dart`.
- [x] `README.md` atualizado: tabela "Os jogos", contagem de decks e roadmap.

---

## Fora de escopo deste plano (não fazer agora)

- Qualquer coisa em rede: Impostor multiplayer local, "Desenha e adivinha",
  telefone sem fio de desenhos, host-na-TV.
- i18n (`en`) e tema além do que já existe — os três jogos novos só recebem
  conteúdo em `pt_BR`, como o Impostor e o Quem sou eu hoje.
- Som e vibração além do `HapticFeedback` pontual que os widgets já
  reaproveitados (`HoldToReveal`) trazem de graça.
