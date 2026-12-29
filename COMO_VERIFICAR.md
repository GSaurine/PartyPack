# Passo a passo para validar o que foi escrito

Nada aqui foi compilado — não há Flutter no ambiente onde o código foi gerado.
Estes são os passos, na ordem, para o primeiro build. Rode do PowerShell em
`C:\programacao\PartyPack`.

## 1. Versionar antes de qualquer coisa

Importante fazer isto **antes** do passo 3, porque `flutter create` sobrescreve
arquivos.

```powershell
git init
git add -A
git commit -m "feat: monorepo com Quem sou eu, Bomba, Stop e Wavelength"
```

## 2. Conferir a versão do Flutter

```powershell
flutter --version
```

Precisa ser Dart 3.6.0 ou superior (Flutter 3.27+). Se for mais antigo,
`flutter upgrade` — ou me avise e eu troco o workspace por melos.

## 3. Gerar as pastas de plataforma

O código Dart está escrito, mas `android/`, `ios/` e `web/` ainda não existem —
essas pastas são geradas pelo Flutter, não escritas à mão.

```powershell
cd apps\party_pack
flutter create --platforms=android,ios,web --project-name party_pack --org com.gsaurine .
cd ..\..
git checkout -- apps/party_pack/lib apps/party_pack/pubspec.yaml
```

A última linha é o seguro: se o `flutter create` tiver mexido no `lib/` ou no
`pubspec.yaml`, o git devolve as versões corretas.

## 4. Resolver as dependências

```powershell
flutter pub get
```

Um único comando na raiz resolve os quatro pacotes — é o pub workspace
funcionando. Se reclamar de `resolution: workspace`, a versão do Dart é antiga
demais (volte ao passo 2).

## 5. Formatar e aplicar correções automáticas

**Faça isto antes de olhar o resultado do analyze.** O código foi escrito sem um
analisador por perto, então quase certamente há avisos de formatação e de lints
como `prefer_const_constructors` — quase todos têm correção automática.

```powershell
dart format .
dart fix --apply
```

## 6. Analisar

```powershell
flutter analyze
```

Aqui é onde erros reais vão aparecer, se houver: nome de API que mudou entre
versões do Flutter, tipo trocado, import faltando. **Me mande a saída inteira**
que eu corrijo — é para isso que este passo existe.

Candidatos que eu já suspeito, por não ter conseguido checar contra o SDK:

- `Color.withValues(alpha:)` — API do Flutter 3.27+. Em versão anterior, vira
  `withOpacity`. Aparece nas telas de revelação, de turno e de revisão.
- `ColorScheme.surfaceContainer` / `surfaceContainerHighest` — Flutter 3.22+.
- `accelerometerEventStream(samplingPeriod:)` em
  `game_heads_up/lib/src/tilt_source.dart` — API do `sensors_plus` 6.x. Se o pub
  resolver uma versão 5.x, o nome é `accelerometerEvents` (um getter, sem
  parâmetro).

## 7. Testar

```powershell
cd packages\core
dart test
cd ..\..
flutter test
```

Os testes do `core` são os que importam mais: são eles que provam que a lógica
de jogo está correta, incluindo a detecção de inclinação do Quem sou eu, e rodam
em segundos sem emulador nem celular. Se algum falhar, é
porque uma regra ficou diferente do que o teste espera — me diga qual e eu
resolvo.

## 8. Rodar

```powershell
cd apps\party_pack
flutter run -d chrome
```

Dois roteiros para testar na mão:

**Bomba-relógio** — cadastrar 3 jogadores → Bomba-relógio → escolher tema e
faixa do pavio → acender → passar de mão em mão até estourar → conferir que
ninguém viu o tempo restante em momento algum.

**Stop / Adedonha** — mesma mesa → Stop → começar a rodada → "Parou!" →
julgar cada resposta → conferir a tabela categoria × jogador.

**Wavelength** — mesma mesa → Wavelength → segurar para ver o alvo → soltar →
arrastar o palpite → conferir alvo e palpite lado a lado.

**Quem sou eu** — mesma mesa → Quem sou eu → escolher categoria → começar →
"Estou pronto" → contagem 3-2-1 → no Chrome, tocar na metade direita da tela
para acertar e na esquerda para passar → conferir a tela de revisão e corrigir
uma carta → próximo jogador.

O acelerômetro só dá para testar num celular de verdade:

```powershell
flutter devices
flutter run -d <id-do-celular>
```

Vale conferir três coisas no aparelho: que a tela gira para paisagem sozinha ao
começar o turno, que um único movimento do braço marca **uma** carta (é o
`TiltGate` fazendo efeito) e que a orientação volta ao normal ao sair.

## 9. Depois que estiver verde

- Criar o repositório no GitHub e dar push (a CI já está em
  `.github/workflows/ci.yml` e roda sozinha).
- Gravar o GIF do gameplay e colocar no topo do README.
- Ligar o GitHub Pages apontando para o artifact `web` do workflow.
