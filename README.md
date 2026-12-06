# legacy-bridge — o lote em COBOL e o migrado, byte a byte

<!-- APRESENTACAO: gerado por p12-toolbelt/lua/apresenta.lua -->

## Sobre este repositório — **P13 de 14**

### O que este projeto faz

**Programas de banco escritos nos anos 1970, e como trocá-los sem quebrar
nada.**

Bancos, folhas de pagamento e sistemas de governo ainda rodam, hoje, código
escrito em **COBOL** décadas atrás. Ele funciona, ninguém mais quer mexer, e
substituí-lo é arriscado por um motivo simples: **como provar que o programa
novo faz exatamente o que o velho fazia?**

"A gente revisou o código" não é prova.

Aqui um processamento bancário em lote é escrito em COBOL — com os arquivos de
largura fixa da época — e **reescrito em linguagens modernas**. A prova é que
os dois produzem **o mesmo arquivo de saída, byte por byte**.

O projeto também usa linguagens que foram padrão e hoje quase ninguém
conhece, porque é exatamente com elas que o problema real aparece.

### Por que ele existe

Este é o **projeto P13 — `legacy-bridge`**, o décimo terceiro de **catorze projetos** de um portfólio
cuja finalidade é demonstrar domínio do **maior número possível de
linguagens de programação** — hoje **102 linguagens distintas**, e cada
uma **verificada por execução**, não por aparecer numa lista.

São catorze projetos em **quinze repositórios**: o décimo quinto é o **índice**, que guarda o
plano, o ambiente e a contagem do conjunto — e não é um projeto.

O que isso quer dizer, concretamente: nenhuma linguagem entra na contagem
por ter um arquivo no repositório. Ela entra quando existe uma suíte que a
**roda** e compara o resultado com uma referência independente — e quando
essa suíte passa na integração contínua, numa máquina limpa. São
**121 de 132** itens feitos no conjunto.

O índice — o plano dos catorze projetos, o ambiente completo e a contagem
auditável — está em
**[poliglota](https://github.com/Brunowdgaster/poliglota)**, onde este repositório
aparece como **P13**.

### As oito linguagens deste projeto

- **Algol 68**
- **C#**
- **COBOL**
- **Object Pascal**
- **REXX**
- **SQL**
- **VB.NET**
- **bc**

O plano deste projeto previa **onze**, e **oito** estão feitas. O que falta
está nomeado no `ROADMAP.md` do índice, com o motivo — e o motivo nunca
é *"depois eu vejo"*: é hardware que não existe aqui, conta paga, ou
permissão que o ambiente nega.

### As ferramentas usadas, e por quê

A ponte com o legado, e as ferramentas são **as linguagens que ainda rodam
folha de pagamento no mundo real**: `gnucobol` compila COBOL, `regina-rexx`
dá REXX, `fp-compiler` dá Pascal, `algol68g` dá **Algol 68** — o ancestral de
quase tudo — e o `.NET` (ação oficial) representa o lado migrado.
`postgresql` e `sqlite3` guardam os dados dos dois lados.

Nenhuma dessas escolhas é nostalgia: o ponto é que migração de legado se
verifica comparando **saída**, e para comparar saída é preciso o sistema
antigo **rodando**.

Toda ferramenta instalada para este portfólio está registrada no
**[AMBIENTE.md](https://github.com/Brunowdgaster/poliglota/blob/main/AMBIENTE.md)**
do índice — com versão, tamanho em disco, **o comando que a desinstala**
e o motivo de ela existir. **Nada foi pago**: a regra declarada do
portfólio é usar apenas o que é gratuito e sem cadastro.

### Como foi desenvolvido

O lote em COBOL e o lote migrado produzem o **mesmo arquivo**, byte a byte.
É a única forma honesta de dizer que uma migração está correta — "revisamos o
código" não é verificação.

O repositório carrega uma correção minha registrada: eu havia **comitado o
`.Random.seed`** do R, um artefato que muda a cada execução e deixava o
repositório sujo a toda rodada, escondendo mudança de verdade. Está
`gitignore`d e removido do índice, com a causa escrita.

O método é o mesmo nos catorze repositórios: **a afirmação
vem sempre com o comando que a verifica**. Quando uma ferramenta falta, a
suíte diz `pulado` em vez de passar em silêncio — e a variável de
ambiente **`P13_EXIGE=1`** transforma pulo em falha, que é o modo que a
integração contínua usa. *Verde porque a ferramenta faltou* não é verde.

<!-- FIM APRESENTACAO -->

Um lote bancário em **COBOL**, com arquivos de largura fixa, migrado para
**C#** e **VB.NET** — e a equivalência provada por `cmp`, não por confiança.

> **Status:** 5 das 9 linguagens previstas, com **24 verificações**. COBOL,
> C#, VB.NET e Object Pascal estão completos e produzem o **mesmo arquivo,
> byte a byte**. Ver [Roadmap](#roadmap).

## A prova, em uma linha

```
  ok    C# com decimal: IDÊNTICO ao COBOL, byte a byte
  ok    VB.NET: IDÊNTICO ao COBOL, byte a byte
  ok    Object Pascal com Currency: IDÊNTICO ao COBOL, byte a byte
  ok    C# com double diverge em 2 registro(s), como previsto
  ok    o Double do Pascal e o do C# erram IDENTICAMENTE: é o tipo
        < 00000013+000000140000+00000000400000000+000000140004
        > 00000013+000000140000+00000000300000000+000000140003
```

Quatro implementações da mesma regra sobre 14 contas, em linguagens de **três
épocas** — COBOL de 1959, Object Pascal de 1986, C# e VB.NET de 2000. Todas
idênticas ao original.

E duas delas, com **um único tipo trocado**, perdem um centavo — e perdem
**exatamente o mesmo centavo**, byte a byte entre si.

> Se o erro fosse da linguagem, dois `double` de linguagens diferentes
> errariam de formas diferentes. Eles erram identicamente: **o defeito é do
> tipo, não de quem o usa.**

## Por que `cmp`, e não tolerância

O `p05-datalab` deste portfólio compara com tolerância justificada, porque o
domínio é ponto flutuante e exigir igualdade reprovaria implementações
corretas.

**Aqui é o contrário, e por um motivo de domínio:** dinheiro é decimal de
ponto fixo, e em decimal de ponto fixo a resposta certa é **uma só**. Se esta
migração precisasse de tolerância, ela estaria errada.

A diferença entre os dois projetos não é de rigor — é de qual tipo o problema
pede.

## O que faz COBOL ainda rodar dinheiro

Três linhas, e não inércia:

```cobol
01 WS-SALDO  PIC S9(10)V99.
COMPUTE WS-JUROS ROUNDED = WS-SALDO * (REG-TAXA / 10000) / 12
MOVE WS-SALDO TO REL-SALDO
```

`PIC S9(10)V99` declara um **decimal de ponto fixo** com exatamente duas
casas. Não é `double`, não é aproximação binária: `0,10` é exatamente um
décimo, e somar centavos mil vezes dá o valor certo.

`COMPUTE ... ROUNDED` arredonda de forma especificada **pelo padrão da
linguagem**, não pela biblioteca que por acaso está ligada. E `MOVE` entre
`PICTURE`s diferentes trunca ou estende de forma definida, com as regras
escritas desde 1985.

> Nenhuma linguagem de propósito geral criada depois tratou dinheiro como tipo
> de primeira classe. O `decimal` do C# é o primeiro equivalente real — e é
> por isso que esta migração é possível byte a byte.

## As três coisas que a migração tem de acertar

### 1. `decimal`, e não `double`

O `--double` do C# é a **mesma regra, mesma ordem de operações, mesmo
arredondamento pedido**. Só o tipo muda. E ele diverge.

```
conta 13: saldo 1400,00 a 0,03% ao ano
  juros exatos:  0,035   (= 1400 × 0,0003 ÷ 12)
  em decimal:    0,04    meio para longe de zero
  em double:     0,03    um centavo a menos
```

`0,0003` não é representável em binário. O produto cai logo abaixo de `0,035`,
e o arredondamento desce em vez de subir.

### 2. `MidpointRounding.AwayFromZero`, explícito

O `ROUNDED` do COBOL arredonda meio **para longe de zero**: `0,005 → 0,01`.

O `Math.Round` do C# arredonda meio **para o par** por padrão: `0,005 → 0,00`,
porque zero é par.

São resultados diferentes, e é a primeira coisa que quebra numa migração de
COBOL para .NET. A conta `00000003` existe só para fixar isso.

### 3. O terminador de linha não pode ser decisão do sistema operacional

`NewLine = "\n"` explícito nas duas implementações .NET. No Windows o padrão
seria `\r\n`, e o arquivo deixaria de ser idêntico ao do COBOL em Linux.

Num projeto cuja prova é `cmp`, isso não é detalhe de portabilidade — é a
prova inteira.

## A previsão falhou primeiro, e eu procurei o contraexemplo

A primeira versão do conjunto de dados tinha 12 contas escolhidas à mão, e o
modo `--double` saiu **idêntico** ao COBOL. A afirmação "`double` está errado
para dinheiro" é verdadeira, mas aqueles 12 registros não a exibiam.

Em vez de afrouxar a afirmação, um programa varreu **saldos de 0,01 a 2000,00
contra taxas de 1 a 2500 pontos-base**, emulando os dois caminhos, e achou
onde eles divergem. As contas `00000013` e `00000014` vieram dessa busca, e
está escrito em `dados/gera.py` que vieram.

Taxas de 0,03 % ao ano são realistas — é a ordem de uma tarifa de custódia. E
é justamente em valor pequeno sobre saldo grande que o centavo perdido passa
despercebido.

## VB.NET, e três erros que custaram tempo

VB.NET está aqui porque foi a ponte que existiu de verdade: quando o VB6 saiu
de suporte, milhares de sistemas corporativos foram para VB.NET em vez de C#,
porque a sintaxe era familiar. Muitos nunca saíram de lá.

E ele produz o mesmo arquivo byte a byte — **a escolha entre VB.NET e C# é de
equipe, não de resultado.**

Fazê-lo compilar custou três tentativas, todas com a mesma mensagem:

```
BC30420: 'Sub Main' was not found in 'LegacyBridge.Juros'
```

| tentativa | hipótese | resultado |
|---|---|---|
| 1 | `Friend Module` esconde o ponto de entrada | errado |
| 2 | o declarador de array: `args() As String` em vez de `args As String()` | errado (embora a forma correta seja essa) |
| 3 | **testar o mínimo** em vez de supor | achou |

A causa: **o VB.NET prepende o `RootNamespace` do projeto ao namespace
declarado no arquivo.** Com `RootNamespace=LegacyBridge` no `.vbproj` e
`Namespace LegacyBridge` no `.vb`, o tipo real é
`LegacyBridge.LegacyBridge.Juros` — e o `StartupObject` não resolve.

No C# ao lado, o namespace do arquivo é **absoluto**, e `RootNamespace` só
afeta arquivos novos criados por ferramenta. **Duas linguagens da mesma
plataforma, com regra oposta para a mesma propriedade de projeto** — e nada no
erro aponta para isso.

A lição é a de sempre neste portfólio: a terceira tentativa foi a que parou de
supor e mediu.

## Object Pascal, e o bug que escondia o bug

O Object Pascal entra como o **cliente desktop** que acompanha o lote — o
arranjo é tão comum que virou arquétipo: processamento noturno em COBOL no
mainframe, e o atendente num aplicativo Delphi lendo os mesmos arquivos.
Quando o COBOL é migrado, o cliente tem de continuar concordando.

E ele tem o **mesmo par de tipos** que o C#, com nomes ainda mais explícitos:

| | para dinheiro | binário |
|---|---|---|
| **C#** | `decimal` (128 bits) | `double` |
| **Object Pascal** | `Currency` (Int64 escalado por 10 000, 4 casas) | `Double` |

`Currency` bate byte a byte com o COBOL. `Double` perde o centavo. Igual.

### Mas o `--double` do Pascal concordava com o COBOL, e por acidente

A primeira versão passou no teste errado: ela **não divergia**. Em vez de
aceitar, uma sonda mediu o porquê — e o achado é melhor que a demonstração
original.

`pascal/sonda_precisao.pas` imprime a mesma fração em três formas:

```
a fracao taxa/10000, em tres formas:
  constante literal : 0.00030000001424923539
  variavel Double   : 0.00029999999999999997
  variavel Single   : 0.00030000001424923539
```

**O FPC avalia `Integer / <literal real>` em precisão simples**, não em
`Double`. O erro relativo é `4,7e-08` — **cinco ordens de grandeza pior** que
o `1,1e-16` do `Double`.

E a consequência:

```
os juros, e o centavo que cada um grava:
  com constante literal: 0.03500000166241079600  -> 4
  com variavel Double  : 0.03499999999999999600  -> 3
```

O erro de precisão empurrou o valor para o **outro lado** do meio centavo, e
o programa gravava o centavo certo por um motivo errado.

> **Dois defeitos que se cancelam é o pior caso de correção que existe:** o
> teste passa, a demonstração parece funcionar, e o programa está errado por
> dois motivos ao mesmo tempo.

A correção são três constantes com tipo declarado (`DIVISOR_TAXA: Double =
10000.0`), e a suíte tem dois testes para isso: um que exige as constantes
tipadas no **código** — distinguindo código de comentário, porque o
comentário cita a forma errada para explicá-la — e um que **roda a sonda** e
exige que ela ainda reproduza o achado. Evidência que não executa envelhece
em silêncio.

## SQL: o mesmo arquivo, dois motores, 13 de 14 contas erradas

`sql/juros.sql` é **um arquivo**, executado sem alteração em PostgreSQL e
SQLite. O que muda é só a carga do arquivo de largura fixa, que fica no
`sql/roda.sh` — porque carregar arquivo é a única parte que o SQL padrão nunca
especificou.

O resultado:

| motor | saída |
|---|---|
| **PostgreSQL** | **idêntica ao COBOL, byte a byte**, nas 14 contas |
| **SQLite** | **13 das 14 contas erradas** |

### Por que o SQL acerta: `NUMERIC` é a mesma ideia do `PICTURE`

O problema central deste projeto — **dinheiro não é ponto flutuante** — tem no
SQL a resposta mais antiga de todas as linguagens aqui:

| | resolveu em |
|---|---|
| COBOL, `PICTURE 9(10)V99` | 1959 |
| SQL, `NUMERIC(p, s)` | 1992 (SQL-92) |
| C#, `decimal` | 2002 |

As três são a mesma coisa: ponto fixo decimal, exato. E o `ROUND` do
PostgreSQL sobre `NUMERIC` arredonda **meio para longe de zero** — que é
exatamente o `ROUNDED` do COBOL, **por omissão**. O C# precisou de
`MidpointRounding.AwayFromZero` explícito; o PostgreSQL acerta sem pedir.

### Por que o SQLite erra, e não é o que eu previ

Eu havia escrito no arquivo que o SQLite "trata o valor como `REAL`, ou seja
`double`". **Medido, é pior:**

```
sqlite> SELECT typeof(CAST('000000000120' AS NUMERIC));
integer
sqlite> SELECT CAST('000000000120' AS NUMERIC) / 100;
1
sqlite> SELECT CAST('1250' AS NUMERIC) / 10000;
0
```

O SQLite tem **afinidade** de tipo, não tipo. `NUMERIC` converte a string para
`integer` quando ela parece um inteiro — e `integer / integer` **trunca**.
Então `120 / 100` é `1` em vez de `1,20`, e `1250 / 10000` é **zero**: todos
os juros do lote saem nulos.

A mesma coluna chega a guardar tipos diferentes conforme o valor:

```sql
CREATE TABLE t (v NUMERIC(12,2));
INSERT INTO t VALUES (1.20), (120);
-- v=1.2  typeof=real   |   v=120  typeof=integer
```

E nada avisa em nenhum desses passos.

### A "correção óbvia" troca um erro catastrófico por um silencioso

A reação natural é trocar `/ 100` por `/ 100.0`. Medi, numa sonda com as 15
divisões do arquivo trocadas:

| divisão | contas erradas |
|---|---|
| `/ 100` (inteira) | **13 de 14** |
| `/ 100.0` (real) | **2 de 14** |

E as duas que sobram são **as contas 13 e 14**, que existem neste conjunto
justamente para testar arredondamento:

| | conta 13 | conta 14 |
|---|---|---|
| cálculo | 1400,00 × 0,03 % ÷ 12 | 840,00 × 0,05 % ÷ 12 |
| resultado exato | **0,035** | **0,035** |
| COBOL (`ROUNDED`) | 0,04 | 0,04 |
| SQLite, divisão real | **0,03** | **0,03** |

`0,035` **não é representável em binário**. O `double` mais próximo fica
*abaixo* do empate — então a pergunta "meio para cima ou meio para o par?"
nunca chega a ser feita: o valor simplesmente não está no meio.

> É o projeto inteiro em duas contas: o erro que se vê — 13 de 14 — se corrige
> num minuto. O que fica — 2 de 14 — só aparece quando alguém confere centavo
> por centavo.

A suíte **exige** a divergência: se o SQLite passar a bater, a afirmação acima
ficou obsoleta e o teste falha. É o mesmo desenho do `--double` do C# e do
Pascal.

### E o conselho que eu mesmo escrevi era a causa do bug

O comentário original do `juros.sql` dizia:

> *"a divisão precisa ser `/ 100` sobre NUMERIC, nunca `/ 100.0`, porque
> dividir por inteiro mantém o tipo."*

Está **certo no PostgreSQL** e é **exatamente o que quebra no SQLite**, onde
"manter o tipo" significa manter `integer`. O arquivo ficou com `/ 100` de
propósito — o PostgreSQL é o alvo da migração e a divergência é o conteúdo —
mas a frase foi corrigida para dizer isso.

### Dois defeitos meus no caminho, e por que estão escritos

**A carga do SQLite punha o arquivo inteiro numa linha.** `.import` com
`.mode ascii` usa 0x1F e 0x1E como separadores, e o arquivo não tem nenhum dos
dois — então os 1378 caracteres entraram como um único registro. O `SUBSTR`
pegou os 26 primeiros, a conta 1 foi calculada, e a saída teve **uma** linha
em vez de catorze, com números plausíveis.

O `diff` contra o COBOL diria *"13 de 14 divergiram"*, e eu teria registrado
uma falha de carga como divergência numérica. Agora o runner **confere a
contagem** antes de comparar, e a suíte falha com mensagem própria se os
arquivos tiverem tamanhos diferentes.

**E `LPAD` não existe no SQLite.** A primeira versão do arquivo usava `LPAD(x,
12, '0')` afirmando que ele "existe nos dois motores" — não existe, é extensão
de PostgreSQL e Oracle. A alternativa óbvia (`SUBSTR(s, -12)`) também não
serve: o SQLite conta do fim com índice negativo e o **PostgreSQL não**.

A forma portátil é a verbosa: concatenar zeros e recortar com `SUBSTR` e
`LENGTH`. É o arquivo demonstrando o próprio assunto — **o SQL que roda em
dois motores é bem menor do que parece, e a parte que não roda só aparece
quando se testa nos dois.**

## `bc`: o único em que a regra de arredondamento é código visível

O `bc` entra como o **quinto modelo aritmético** do projeto — e o que o torna
valioso aqui não é a precisão arbitrária, é a **ausência**.

Não há `round()`. Não há modo de arredondamento. Não há padrão da linguagem
para herdar sem perceber. A divisão trunca em direção a zero — medido, `-7/2`
dá `-3` — e é tudo.

| linguagem | o que ela traz de berço |
|---|---|
| **COBOL** | `ROUNDED` = meio para **longe de zero** |
| **C#** | `Math.Round` = meio para o **par** |
| **`bc`** | **nada** — a regra são sete linhas que alguém escreveu |

Por isso a definição vive num arquivo próprio,
[`bc/arred.bc`](bc/arred.bc), e a suíte a **troca** para provar que está sendo
exercida:

```
ok    bc == COBOL, byte a byte
ok    truncar em vez de arredondar quebra 6 contas
ok    meio-para-o-PAR (o padrao do C#) erra SO na conta 00000003
```

A segunda linha e a terceira respondem perguntas **diferentes**, e é por isso
que existem as duas:

- **truncar** é o erro mais fácil de cometer em `bc`, porque a divisão já
  trunca e *parece* arredondar. Quebra **6 contas** — qualquer fração a partir
  de meio;
- **meio-para-o-par** é a mutação sutil: acerta tudo em que a fração não é
  exatamente meio, e erra **só no empate**. Os juros caem de `0,01` para
  `0,00` porque zero é par.

Essa última é literalmente a migração COBOL → .NET quebrando. **Um conjunto de
dados sem caso de empate não notaria** — que é exatamente como o defeito chega
à produção.

### A primeira versão dessa prova provou a afirmação errada

Escrevi o passo mutando a truncagem e afirmando que ele quebraria a conta
`00000003`, *o empate*. A suíte respondeu que quebrou a `00000001`.

Truncar difere de arredondar em **qualquer** fração ≥ meio, não só no empate.
A mutação estava certa; a explicação que eu pendurei nela, não — e o empate
exige a outra mutação, a do meio-para-o-par.

> A guarda pegou porque eu havia afirmado **qual** conta deveria quebrar, em
> vez de só exigir que alguma quebrasse. Uma asserção vaga teria passado verde
> com a explicação errada dentro.

### E rodar como root escondeu um defeito de permissão até a CI

A primeira versão escrevia os temporários em `/tmp_bc_saida.$$` — que **não é
`/tmp`**: é um arquivo chamado `tmp_bc_saida.NNN` na **raiz do sistema**.

No WSL desta máquina o shell roda como root. O arquivo era criado sem
reclamar, a suíte passava, e eu não tinha como notar.

Na CI o usuário não é root. A criação falhou, o `bc` nunca rodou, e o sintoma
no log foi:

```
./bc/juros.sh: line 114: printf: write error: Broken pipe
```

O lado de escrita do pipe descobrindo que ninguém estava lendo. **A mensagem
não fala de permissão em lugar nenhum** — e o passo reportou *"o bc falhou"*
quando o `bc` nunca tinha sido chamado.

> Rodar como root esconde defeitos de permissão, e este ficou escondido
> exatamente até sair da minha máquina. A correção usa `mktemp` com `trap` na
> saída, que também limpa quando o script morre por erro.

### E o `bc` não tem string — o shell recorta, o `bc` calcula

`x = "abc"` responde `syntax error`. O `bc` não sabe recortar um registro de
largura fixa, e nunca soube: ele é a calculadora que o shell **chama**.

Dividir assim é como o `bc` aparece em scripts de produção há quarenta anos.
Fingir que ele faz o trabalho todo exigiria contorções que nenhum script real
teria, e mediria a minha criatividade em vez da aritmética dele.

## Algol 68: a linguagem sem tipo decimal, e um limite da própria tese

Algol 68 (1968) não tem tipo decimal. Não tem `PACKED-DECIMAL` como o COBOL,
nem `DECIMAL` como o SQL, nem `decimal` como o C#, nem escala arbitrária como o
`bc`. Tem **`INT` e `REAL`** — inteiro binário e ponto flutuante binário.

Isso faz dela o caso puro da tese do projeto: sem tipo decimal, a única saída
correta é fazer **tudo em centavos**. O lote em `algol68/juros.a68` é idêntico
ao COBOL, byte a byte.

### Eu esperava uma divergência, e ela é impossível

Minha ideia era escrever uma variante em `REAL` e exigir que divergisse, como
`saida/double.dat` e `saida/pascal_double.dat` já fazem. **Ela não divergiu** —
nem no corpus, nem em entradas feitas à mão para estourar a mantissa, nem nos
casos de meio exato.

E não foi sorte. É impossível, por duas razões independentes:

**1. O formato de saída impede a perda de precisão.** O campo de juros é
`S9(7)V99` — nove dígitos. Então:

```
|juros| ≤ 999 999 999 centavos
juros = arred(saldo × taxa / 120000)
       ⇒  saldo × taxa ≤ ~1,2 × 10¹⁴
```

Um `REAL` de 64 bits tem 53 bits de mantissa, e **2⁵³ = 9,007 × 10¹⁵** —
setenta e cinco vezes maior. Qualquer entrada cujo produto estourasse a
mantissa produziria um juros que **não cabe no registro**, e o lote a recusa
antes de calcular. Medido: a sonda com saldo e taxa máximos para em
`campo nao cabe: 83325000000`.

**2. O `ROUND` do Algol 68 já é a regra do COBOL.** Medido nos quatro casos de
meio exato:

| | `0,5` | `-0,5` | `1,5` | `2,5` |
|---|---|---|---|---|
| Algol 68 `ROUND` | **1** | **−1** | **2** | **3** |
| C# (meio-para-o-par) | 0 | 0 | 2 | 2 |

É meio **para longe de zero**, igual ao `ROUNDED` do COBOL.

A variante foi **removida**. Um teste que passa sem poder falhar é pior que
teste nenhum — é a terceira vez que este portfólio descarta uma mutação
incapaz de mutar, e a primeira em que o motivo é **demonstrável** em vez de
circunstancial.

### O erro de ponto flutuante existe. Ele só não chega a este cálculo.

[`algol68/por_que_centavos.a68`](algol68/por_que_centavos.a68) mede onde ele
está, e o resultado é mais incômodo que uma divergência no arquivo:

```
soma de 0,01 cem vezes, em REAL:
  impresso:  1.00000000000000000
  acc = 1,0? NAO
  diferenca: +6661.34e-19

o mesmo em centavos, em INT:
  c = 100?   sim
```

**Dezessete casas depois da vírgula e o valor imprime como exato.** Um
relatório com duas casas mostraria `1,00` e estaria errado, e **nenhuma
inspeção visual o pegaria**. O que pega é a comparação — que é exatamente por
que esta suíte usa `cmp` byte a byte e não leitura.

### O achado de sintaxe: um comentário não pode citar os delimitadores dele

Levei **três tentativas** para compilar este arquivo, com três sintomas que
todos apontaram para o lugar errado.

| tentativa | o que eu escrevi | o erro |
|---|---|---|
| 1 | `CO ... do COBOL ... CO` | `unworthy character` na **linha 64** |
| 2 | `COMMENT ... o C# ... COMMENT` | `unterminated comment` |
| 3 | nota citando `COMMENT` e `COBOL` | `tag "COBOL" has not been declared` |

O Algol 68 tem **três** formas de comentário — `CO`, `COMMENT` e a cerquilha —
e o Genie reconhece todas **dentro** de qualquer uma delas, sem escape:

- a forma breve `CO` casa como **prefixo**: a palavra **COBOL** fecha o
  comentário na terceira letra. O erro acusou a linha 64, que começa com
  "Como" — outra palavra em `CO`, a primeira que o compilador tentou ler como
  código **duas linhas depois** da causa;
- a cerquilha de **`C#`** abriu um comentário que nunca fechou;
- e a nota que **explicava** isso não podia nomear os delimitadores, porque
  nomeá-los fechava o comentário que a continha.

Num projeto sobre **migração de COBOL para .NET**, os delimitadores de
comentário do Algol 68 são exatamente as duas palavras que o texto precisa
citar. Por isso aparecem com hifens no código-fonte.

### E `AND` não faz curto-circuito

```algol68
IF ABS saldo /= 0 AND ABS taxa > max int OVER ABS saldo   -- division by zero
```

Em Algol 68 o `AND` é um **operador**, não uma estrutura de controle: os dois
lados são sempre avaliados. A guarda `saldo /= 0` **não protege** a divisão do
outro lado, e o erro de execução acusou **a linha escrita para impedi-lo**.

O Genie aceita `ANDTH` e `ANDF`, que curto-circuitam, mas avisa
`and-function is an extension` — não são Algol 68 padrão. O código usa `IF`
aninhado.

É a mesma classe de erro que uma migração real encontra: **a construção existe
nas duas linguagens, com a mesma aparência e semântica diferente.**

## Os casos de borda, e por que cada um existe

| conta | o que ela fixa |
|---|---|
| `00000003` | juros de **exatamente meio centavo** — onde o modo de arredondamento decide |
| `00000006` | saldo negativo: sinal separado e juros negativos |
| `00000007` | `999,99` — um centavo **abaixo** da faixa de tarifa |
| `00000008` | `1000,00` exato — **na** fronteira, e `<` estrito põe na tarifa baixa |
| `00000011` | tarifa do tipo `I` presa no **mínimo** de 2,00 |
| `00000012` | tarifa do tipo `I` presa no **máximo** de 50,00 |
| `00000013`, `00000014` | **achadas por busca**: onde o `double` perde um centavo |

Fronteira de faixa e empate de arredondamento são onde migração de legado
falha, e a suíte confere cada um por `grep` no relatório — não a média.

## E o lote vazio tem de falhar

```
  ok    entrada vazia faz o lote falhar, em vez de reportar sucesso
```

Um batch que termina em zero tendo processado nada é a falha mais calada que
existe: o escalonador marca sucesso, e ninguém olha o arquivo. O COBOL devolve
`RETURN-CODE 65`, e a suíte verifica.

## O formato de largura fixa

Está especificado ao caractere em **[FORMATO.md](FORMATO.md)** — entrada de 26
posições, saída de 52, com ponto decimal **implícito** e sinal **separado à
esquerda**.

O ponto implícito não é economia de espaço: é uma decisão de **tipo**.
`000000100000` é `1000,00`, e o `V` do `PIC 9(10)V99` marca onde o ponto
estaria. Não há `0,1` que não se representa, porque não há binário no
caminho.

## Rodando

```bash
sudo apt-get install -y gnucobol
# o .NET SDK 10 também é necessário
./verifica.sh
```

A suíte **pula** o que não está instalado, e `P13_EXIGE=1` transforma todo
"pulado" em falha — que é o que o CI liga.

## Roadmap

| linguagem | o que mostra | situação |
|---|---|---|
| **COBOL** | o sistema original, e a especificação executável | ✅ feito |
| **C#** | o destino da migração, com `decimal` — e a armadilha do `double` ao lado | ✅ feito |
| **VB.NET** | a ponte que as empresas de fato usaram | ✅ feito |
| **Object Pascal** | o cliente desktop, e o mesmo par `Currency`/`Double` | ✅ feito |
| **SQL** | que o mesmo arquivo em dois motores dá **13 de 14 contas erradas** num deles | ✅ feito |
| **Algol 68** | o avô das estruturadas, **sem tipo decimal nenhum** — e o limite medido da tese | ✅ feito |
| **PL/I** | o outro dialeto de mainframe — Iron Spring, gratuito para Linux | a fazer |
| **RPG** | IBM i, via PUB400.com (sistema público e gratuito) | a fazer — exige conta |
| **ABAP** | SAP, via BTP Trial | a fazer — conta de 90 dias |
| **Apex** | Salesforce, org de desenvolvedor gratuita | a fazer — exige conta |

Os quatro últimos entram como **módulos equivalentes documentados**: a mesma
regra de negócio traduzida, mais um ensaio sobre o ecossistema de cada um. É o
que o plano original pede, e é honesto sobre o que cada ambiente permite
automatizar.

## Licença

MIT, em `LICENSE`.

## REXX — a linguagem de script do mainframe

[`rexx/juros.rexx`](rexx/juros.rexx) — **idêntico ao COBOL, byte a byte.**

REXX está aqui porque é o que se encontra **ao lado** do COBOL: é o que
orquestra o JCL, o que faz o relatório rápido, o que alguém escreveu em 1992 e
ninguém ousa tocar. E porque tem a propriedade que este projeto mede —
**aritmética decimal de precisão arbitrária, nativa**, sem biblioteca.

### O que uma sonda respondeu antes da primeira linha

| | REXX | consequência |
|---|---|---|
| `NUMERIC DIGITS` padrão | **9** | `9999999999.99 + 0.01` → `1.00000000E+10` |
| `FORMAT(0.005,,2)` | `0.01` | **igual ao `ROUNDED` do COBOL** |
| `FORMAT(0.025,,2)` | `0.03` | meio-par daria `0.02` |
| `rexx arq.rexx` | *Program was not found* | o Regina não procura no diretório atual |

O segundo ponto merece ser dito com clareza, porque é uma **vantagem sobre o
C#**: o C# arredonda meio-para-o-par por padrão e precisa de
`MidpointRounding.AwayFromZero` explícito para bater com o COBOL. **Em REXX o
padrão já é o do COBOL.** Não é sorte — as duas linguagens vêm do mesmo mundo
e do mesmo problema.

### A prova de mutação do `numeric digits 25`

O arquivo declara `numeric digits 25` na primeira linha executável. Isso é uma
**afirmação**, e afirmação não é prova.

A suíte gera a mesma implementação com o padrão de 9 e **exige que ela
falhe**:

```
ok    REXX com NUMERIC DIGITS 25: IDÊNTICO ao COBOL, byte a byte
ok    o REXX com DIGITS 9 (padrão) falha: o `numeric digits 25` é necessário
ok    a falha do DIGITS 9 diz o motivo: valor nao numerico apos formatar: 1E+12
ok    o REXX não deixou arquivo de lixo no diretório
```

**E a primeira versão dessa prova não funcionou**, pelo motivo mais instrutivo
possível: a implementação com `DIGITS 9` saía com código 1 e **nenhuma
mensagem**. Duas armadilhas do REXX, juntas:

1. **`call lineout 'STDERR', msg` não escreve no stderr.** O Regina trata
   `STDERR` como nome de arquivo comum e **cria um arquivo chamado `STDERR`**
   no diretório. O nome certo é o pseudo-fluxo `<stderr>`.

2. **`PROCEDURE` sem `EXPOSE` esconde todas as variáveis do chamador** — e uma
   variável não definida em REXX **vale o próprio nome em maiúsculas**. Então
   `call lineout ERRO, msg` dentro de um `procedure` sem `expose ERRO`
   escreveu num arquivo chamado `ERRO`.

Dois arquivos de lixo apareceram neste diretório antes de isso ser notado. A
lição é a mesma das duas: **em REXX, escrever no lugar errado é
indistinguível de escrever no lugar certo**, até alguém olhar o diretório — e
por isso a suíte agora tem um passo que falha se `STDERR` ou `ERRO` existirem.

## A conta 00000015, e o defeito que ela achou no Object Pascal

O `FORMATO.md` declara o saldo como `9(10)V99` — até 9.999.999.999,99. As 14
contas do conjunto **não passavam de 900.000,00**, que são oito dígitos
significativos. *O limite que o próprio formato declara nunca tinha sido
exercitado.*

A conta `00000015` tem saldo `9876543210,99` — **doze** dígitos
significativos, taxa de 1 ponto-base e tipo `P`. Os dois últimos são
deliberados: com uma taxa comum os juros estourariam o campo `S9(7)V99`, e o
caso mediria transbordo de relatório em vez de precisão de tipo. **Dois
defeitos no mesmo registro não provam nenhum dos dois.**

### O que ela achou

O projeto afirma, e testa, que *"o Double do Pascal e o do C# erram
identicamente: o defeito é do tipo, não de quem o usa"*. Com a conta nova,
**os dois passaram a divergir entre si**:

```
C#     00000015+987654321099+...
Pascal 00000015+987654348800+...
```

`9876543488,00` é `9876543210,99` arredondado a **float32**. O caminho
`double` do Pascal estava calculando em **Single** — e isso é o trapaça que
este projeto **já documentava**: o FPC avalia literal real em Single, e há até
uma sonda (`pascal/sonda_precisao.pas`) que mede isso.

A correção anterior tinha criado três constantes tipadas — `DIVISOR_TAXA`,
`DIVISOR_MES`, `DIVISOR_MIL` — e **deixado passar uma quarta divisão**, o
`/ 100.0` da leitura do saldo. Corrigida com `DIVISOR_CENT`.

### E o teste que deveria ter pego isso também estava errado

Ele procurava a **string exata** `Taxa / 10000.0`:

```python
if 'Taxa / 10000.0' in codigo:
    problemas.append('divisor LITERAL no codigo: o FPC avalia em Single')
```

Isso é a **memória de um defeito**, não uma regra — e um teste que procura a
string de um bug conhecido não protege contra o próximo. Agora ele procura o
**padrão**, qualquer literal real usado como divisor, e o passo foi verificado
por mutação: reintroduzindo o `/ 100.0`, ele falha nomeando o divisor.

O limite da checagem está escrito ao lado dela em vez de escondido: ela pega
literal como **divisor**, não como parcela ou fator, porque distinguir esses
exigiria saber o tipo do outro operando — um analisador de verdade, não uma
varredura de texto. O divisor é o caso que já mordeu **duas vezes**.
