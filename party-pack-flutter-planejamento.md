# Party Pack — Planejamento de Portfólio em Flutter

> **Nota (22/09/2026):** o jogo do **Impostor** foi removido do projeto a
> pedido do autor. As menções a ele neste documento são históricas — ele
> servia de referência de padrão quando os outros jogos foram escritos.

Coleção de party games locais ("celular na mesa") para publicar no GitHub e usar como
peça central de currículo.

---

## 1. Estratégia geral

**Faça um monorepo, não dez repositórios pequenos.**

Um app único chamado *Party Pack*, com menu inicial e vários jogos dentro, com um
pacote compartilhado de tema, componentes, timer, gerenciamento de jogadores e som.
Isso demonstra **arquitetura modular** — que vale muito mais numa entrevista do que
quantidade de repositórios.

Ordem sugerida de execução:

1. Escolher 1 jogo simples e terminar 100% (incluindo README, CI e build web).
2. Extrair o que for reutilizável para o pacote `core`.
3. Adicionar o 2º e 3º jogos — que devem sair muito mais rápido.
4. Só então partir para um jogo em rede.

Um jogo acabado com polimento vale mais que cinco pela metade.

---

## 2. Catálogo de jogos

### Nível 1 — Pass-and-play, sem backend

Um fim de semana cada. Ideais para começar.

| Jogo | Descrição | O que demonstra |
|---|---|---|
| **Quem sou eu / Heads Up** | Celular na testa, inclinar para baixo acerta, para cima passa | Acelerômetro (`sensors_plus`), timer, decks por categoria, som e vibração |
| **Bomba-relógio** | Categoria na tela, celular passa de mão em mão, cada um fala uma palavra até o timer aleatório "explodir" | Timer com duração aleatória oculta, áudio crescente, feedback tátil |
| **Stop / Adedonha** | Sorteia a letra, cronômetro compartilhado, tela de conferência com votação | Modelagem de rodadas, pontuação, persistência local |
| **Sorteio por toque** (estilo Chwazi) | Todos põem um dedo na tela, um círculo é sorteado | Multitouch, `CustomPainter`, animação |

O sorteio por toque é um mini-projeto de uma tarde — funciona muito bem como
utilitário embutido no menu principal (para decidir quem começa).

### Nível 2 — Mais lógica de jogo

| Jogo | Descrição | O que demonstra |
|---|---|---|
| **Impostor / palavra secreta** | Todos recebem a mesma palavra, menos um; passa o celular para cada um ver a sua, depois discussão e votação no app | Máquina de estados completa: setup → revelação → discussão → votação → resultado |
| **Wavelength** | Um jogador vê um ponteiro escondido numa escala entre dois conceitos opostos e dá uma dica; os outros posicionam | Animação, `CustomPainter`, pontuação por proximidade |
| **Perfil** | Dicas reveladas uma a uma, pontuação decrescente | Estado de rodada, banco de conteúdo estruturado |
| **Mímica por times** | Placar, rodadas alternadas, banco de palavras com níveis | Gerenciamento de times, placar persistente |

O **Impostor** é a melhor relação esforço/impressão desta lista: a máquina de estados
é exatamente o tipo de código que um avaliador técnico vai abrir e ler.

### Nível 3 — Avançado, é o que destaca de verdade

| Jogo | Descrição | O que demonstra |
|---|---|---|
| **Multiplayer em rede local** | Cada um no seu celular, sem servidor, via `nearby_connections` ou descoberta mDNS/UDP | Rede P2P, serialização, tratamento de desconexão — raríssimo em portfólios júnior |
| **Host na TV + celulares como controle** (estilo Jackbox) | Flutter Web/Desktop como tela principal, celulares entram por código de sala | Arquitetura cliente-servidor, salas, sincronização |
| **Desenha e adivinha** (tipo Gartic) | Traços sincronizados em tempo real | WebSocket, throttling de pontos, reconexão, estado autoritativo |
| **Telefone sem fio de desenhos** | Alterna "escreva uma frase" / "desenhe a frase anterior"; no fim mostra a sequência inteira | Fila de turnos, armazenamento de imagens, replay final |

O replay final do telefone sem fio dá um GIF excelente para o README.

---

## 3. Arquitetura proposta

```
party_pack/
├── melos.yaml                  # ou workspace do pub (Dart 3.6+)
├── packages/
│   ├── core/                   # sem dependência de Flutter, 100% testável
│   │   ├── lib/
│   │   │   ├── models/         # Player, Team, GameConfig, Round, Score
│   │   │   ├── engine/         # regras puras: máquinas de estado, pontuação
│   │   │   └── random/         # Randomizer injetável (seed fixa nos testes)
│   │   └── test/               # o grosso dos testes mora aqui
│   ├── ui_kit/                 # tema, cores, tipografia, botões, cronômetro
│   │   └── lib/
│   ├── game_impostor/
│   ├── game_heads_up/
│   ├── game_bomb/
│   └── game_stop/
└── apps/
    └── party_pack/             # shell: menu, rotas, i18n, injeção
```

Regras que valem a pena seguir:

- `core` **não importa Flutter**. Isso força a lógica a ser testável e é um sinal
  forte de maturidade.
- Aleatoriedade sempre injetada (`Random(seed)` nos testes) — sem isso a lógica
  fica impossível de testar de forma determinística.
- Cada jogo expõe uma interface comum (`GameDescriptor`: id, nome, ícone, número
  mínimo/máximo de jogadores, rota) para o menu montar a lista dinamicamente.

**Stack sugerida**

- Gerenciamento de estado: **Riverpod** (mais moderno e menos verboso que Bloc,
  e igualmente bem visto). Se preferir Bloc, funciona igual.
- Navegação: `go_router`
- Modelos: `freezed` + `json_serializable`
- Persistência: `shared_preferences` (placar e configurações) ou `drift` se quiser
  histórico de partidas
- Som: `audioplayers` ou `just_audio`; vibração: `flutter_vibrate` / `HapticFeedback`
- Sensores: `sensors_plus`

---

## 4. Detalhamento do primeiro jogo — Impostor

Recomendo começar por este: escopo fechado, sem rede, e a lógica é rica o bastante
para render bons testes.

### Modelo de dados

```dart
class Player {
  final String id;
  final String name;
  final int score;
}

enum PlayerRole { crew, impostor }

class RoundAssignment {
  final String playerId;
  final PlayerRole role;
  final String? word;   // null para o impostor no modo "sem pista"
}

class GameConfig {
  final List<Player> players;
  final int impostorCount;
  final String categoryId;
  final bool impostorGetsHint;   // impostor recebe palavra relacionada
  final Duration discussionTime;
  final int roundsToPlay;
}

class Round {
  final int index;
  final String secretWord;
  final List<RoundAssignment> assignments;
  final Map<String, String> votes;   // votante -> votado
  final RoundResult? result;
}
```

### Máquina de estados

```
Setup            → cadastro de jogadores e configuração
   ↓
Dealing          → "Passe o celular para {nome}"
   ↓ (toque e segure para revelar)
Reveal           → mostra papel/palavra só enquanto o dedo estiver na tela
   ↓ (repete até o último jogador)
Discussion       → cronômetro rodando, ordem de fala sugerida
   ↓
Voting           → cada jogador vota (passa o celular ou votação aberta)
   ↓
Result           → revela impostor, aplica pontuação
   ↓
   ├─→ Dealing (próxima rodada)
   └─→ GameOver (placar final)
```

Modele isso como um `sealed class GameState` com Riverpod — cada transição vira um
método testável no `core`, sem tocar em widget nenhum.

### Regras de pontuação (exemplo)

- Impostor não descoberto: **+2** para o impostor
- Impostor descoberto: **+1** para cada tripulante que votou nele
- Impostor descoberto que acerta a palavra secreta: **+1** de consolação

### Detalhes de UX que fazem diferença

- Revelação com **"segure para ver"** — solta o dedo, esconde. Evita que alguém
  espie por cima do ombro e é um detalhe que mostra cuidado com o produto.
- Confirmação antes de passar o celular ("Já viu? Entregue para {próximo}").
- Vibração curta ao trocar de jogador.
- Permitir voltar e corrigir nomes sem perder a partida.

### Testes a escrever

- Distribuição de papéis respeita `impostorCount` e nunca repete jogador
- Com seed fixa, a distribuição é reprodutível
- Pontuação em cada um dos cenários acima
- Empate na votação leva ao estado correto (revotação ou ninguém eliminado)
- Configuração inválida (menos jogadores que o mínimo) é rejeitada

---

## 5. Conteúdo (as palavras)

Ponto subestimado: um party game vive do banco de palavras.

- Guarde em **JSON nos assets**, não hardcoded em Dart.
- Estrutura: `{ "id", "locale", "category", "difficulty", "words": [...] }`
- Separe por locale desde o começo — vira base natural da i18n.
- Uns 30–50 termos por categoria já dão uma partida decente.
- Categorias que funcionam: profissões, lugares, comidas, objetos de casa,
  personagens famosos, esportes, animais, filmes.

---

## 6. Checklist de qualidade do repositório

Isto é o que transforma "um projetinho" em "peça de portfólio".

### README

- [ ] **GIF do gameplay logo no topo** — isso sozinho já muda a impressão
- [ ] Uma frase clara do que é o app
- [ ] Link para a versão web jogável
- [ ] Badge do CI e do coverage
- [ ] Seção de arquitetura com o diagrama de pastas
- [ ] Como rodar localmente
- [ ] Screenshots de cada jogo

### Código

- [ ] `flutter analyze` sem warnings, com `flutter_lints` (ou `very_good_analysis`)
- [ ] Testes unitários cobrindo a lógica de jogo no `core`
- [ ] Ao menos alguns widget tests nas telas principais
- [ ] Sem chaves ou segredos versionados
- [ ] Commits com mensagens decentes (Conventional Commits ajuda)

### CI/CD (GitHub Actions)

- [ ] Workflow rodando `flutter analyze` + `flutter test` em cada push/PR
- [ ] Build de APK anexado como artifact ou release
- [ ] Deploy automático do build web no GitHub Pages

### Produto

- [ ] i18n pt-BR e en
- [ ] Tema claro/escuro
- [ ] Ícone e splash decentes (`flutter_launcher_icons`, `flutter_native_splash`)
- [ ] Funciona offline (é o ponto do jogo)
- [ ] Testado em tela pequena e tablet

---

## 7. Cronograma sugerido

| Semana | Entrega |
|---|---|
| 1 | Monorepo, `ui_kit`, `core`, menu, cadastro de jogadores, **Impostor** completo |
| 2 | Testes, CI, README com GIF, deploy web. **Marco: repositório já apresentável** |
| 3 | Heads Up (acelerômetro) + Bomba-relógio, reaproveitando o `core` |
| 4 | Stop/Adedonha, i18n, tema, polimento |
| 5–6 | Um jogo em rede (Impostor multiplayer local via `nearby_connections`) |
| 7 | Post técnico no LinkedIn/dev.to explicando a arquitetura |

Depois da semana 2 você já tem algo para colocar no currículo. Tudo além disso é
incremento — o que evita o risco clássico de ficar 3 meses sem nada publicável.

---

## 8. O que falar em entrevista

Prepare respostas curtas para:

- **Por que monorepo com pacotes?** Isolamento de responsabilidade, `core` sem
  Flutter e 100% testável, jogos novos entram sem tocar nos existentes.
- **Como testou algo aleatório?** Injeção do `Random` com seed.
- **Como modelou o fluxo do jogo?** `sealed class` + máquina de estados explícita,
  transições impossíveis não compilam.
- **Maior desafio?** (Se fizer o de rede: reconexão e estado autoritativo. É a
  melhor história técnica que este projeto pode gerar.)

---

## 9. Ideias extras para depois

- Modo "criar seu próprio deck" com compartilhamento por QR code
- Estatísticas locais: quem mais venceu, taxa de acerto como impostor
- Acessibilidade: leitor de tela nas telas de revelação, alto contraste
- Sons e feedback tátil configuráveis
- Modo "party host" que sorteia qual jogo jogar em seguida
