#!/usr/bin/env bash
# verifica.sh — a suíte do p13-legacy-bridge.
#
# A prova que este projeto entrega é a que bancos pagam caro: **o lote em
# COBOL e o lote migrado produzem o mesmo arquivo, byte a byte.**
#
# O instrumento é o `cmp`, e isso é deliberado. Ao contrário do
# `p05-datalab`, aqui não há tolerância a definir — porque o domínio é
# decimal de ponto fixo, e em decimal de ponto fixo a resposta certa é uma só.
# Se precisasse de tolerância, a migração estaria errada.
#
# E a suíte **exige que a versão em `double` divirja**: é a previsão do
# projeto, e se um dia ela coincidir, é porque o conjunto de dados perdeu os
# casos de borda.
set -uo pipefail

cd "$(dirname "$0")"

# `build/` guarda saidas intermediarias e e ignorado pelo git. Criar aqui, e
# nao em cada secao que usa, porque a CI falhou justamente por isso: na
# minha maquina o diretorio ja existia de trabalho anterior, e eu nao vi que
# a suite dependia dele existir.
#
# Um `>build/arquivo` com o diretorio ausente nao avisa que o problema e o
# diretorio: diz `No such file or directory` e o passo falha como se a
# ferramenta tivesse errado.
mkdir -p build

OK=0
FALHOU=0
PULADO=0

EXIGE="${P13_EXIGE:-0}"

verde()    { printf '\033[32m%s\033[0m' "$1"; }
vermelho() { printf '\033[31m%s\033[0m' "$1"; }
cinza()    { printf '\033[90m%s\033[0m' "$1"; }

passa() { printf '  %s    %s\n' "$(verde ok)" "$1"; OK=$((OK+1)); }
falha() { printf '  %s %s\n' "$(vermelho FALHA)" "$1"; FALHOU=$((FALHOU+1)); }
pula()  {
    if [ "$EXIGE" = "1" ]; then
        printf '  %s %s\n' "$(vermelho FALHA)" "$1 (P13_EXIGE=1)"
        FALHOU=$((FALHOU+1))
    else
        printf '  %s  %s\n' "$(cinza pulado)" "$1"
        PULADO=$((PULADO+1))
    fi
}
secao() { printf '\n%s\n' "$(cinza "$1")"; }
tem()   { command -v "$1" >/dev/null 2>&1; }

export DOTNET_CLI_TELEMETRY_OPTOUT=1
export DOTNET_NOLOGO=1

mkdir -p saida

printf '\n%s\n' '=============================================================='
printf '%s\n' 'legacy-bridge — o lote em COBOL e o migrado, byte a byte'
printf '%s\n' '=============================================================='

# ---------------------------------------------------------------------------
secao 'dados/ — o formato de largura fixa'

if ! tem python3; then
    pula 'python3 ausente: não posso regerar os dados'
else
    if python3 dados/gera.py >/dev/null 2>&1; then
        passa 'dados/contas.dat é regerado deterministicamente'
    else
        falha 'a geração dos dados falhou'
    fi
fi

# Todo registro com a largura EXATA. Um registro curto lido como se estivesse
# certo produz numeros plausiveis e errados, que e o pior resultado possivel
# num lote financeiro.
larguras=$(awk '{print length}' dados/contas.dat | sort -u | tr '\n' ' ')
if [ "$(printf '%s' "$larguras" | tr -d ' ')" = "26" ]; then
    passa 'todos os registros de entrada têm 26 caracteres'
else
    falha "larguras encontradas na entrada: $larguras"
fi

n_contas=$(wc -l < dados/contas.dat)
if [ "$n_contas" -ge 15 ]; then
    passa "$n_contas contas, com os casos de borda do FORMATO.md"
else
    falha "só $n_contas contas: os casos de borda sumiram"
fi

# ---------------------------------------------------------------------------
secao 'cobol/ — o sistema original, que é a especificação executável'

if ! tem cobc; then
    pula 'cobc ausente: sudo apt-get install gnucobol'
else
    # O aviso `_FORTIFY_SOURCE redefined` vem do gcc invocado pelo cobc nesta
    # distribuicao, e nao do programa COBOL. Filtra-lo por NOME e mais honesto
    # que silenciar tudo: qualquer outro aviso continua aparecendo.
    saida_cob=$(cobc -x -free -Wall -o cobol/juros cobol/juros.cob 2>&1 \
        | grep -vE '_FORTIFY_SOURCE|previous definition|^<command-line>')

    if [ -z "$saida_cob" ] && [ -x cobol/juros ]; then
        passa 'o COBOL compila com -Wall, sem aviso do programa'
    else
        falha 'o COBOL não compila limpo'
        printf '%s\n' "$saida_cob" | head -4 | sed 's/^/        /'
    fi

    if [ -x cobol/juros ]; then
        if ./cobol/juros dados/contas.dat saida/cobol.dat >/dev/null 2>&1; then
            passa 'o lote COBOL roda e grava o relatório'
        else
            falha 'o lote COBOL falhou'
        fi

        larg_rel=$(awk '{print length}' saida/cobol.dat | sort -u | tr -d '\n ')
        if [ "$larg_rel" = "52" ]; then
            passa 'todo registro de saída tem 52 caracteres'
        else
            falha "larguras na saída: $larg_rel"
        fi

        # Um lote vazio tem de FALHAR, e nao terminar em zero. Um batch que
        # reporta sucesso tendo processado nada e a falha mais calada que
        # existe: o escalonador marca ok e ninguem olha o arquivo.
        : > saida/vazio.dat
        if ./cobol/juros saida/vazio.dat saida/lixo.dat >/dev/null 2>&1; then
            falha 'o COBOL aceitou entrada vazia e saiu com zero'
        else
            passa 'entrada vazia faz o lote falhar, em vez de reportar sucesso'
        fi
        rm -f saida/vazio.dat saida/lixo.dat
    fi
fi

# ---------------------------------------------------------------------------
secao 'a migração: C# e VB.NET contra o COBOL'

if ! tem dotnet; then
    pula 'dotnet ausente'
elif [ ! -s saida/cobol.dat ]; then
    pula 'sem o relatório do COBOL não há o que comparar'
else
    # --- C# ---------------------------------------------------------------
    if dotnet build csharp -c Release -v q --nologo >/dev/null 2>&1; then
        passa 'o C# compila com avisos tratados como erro e Nullable ligado'
    else
        falha 'o C# não compila'
    fi

    DLL_CS=$(find csharp/bin -name juros.dll 2>/dev/null | head -1)
    if [ -n "$DLL_CS" ]; then
        dotnet "$DLL_CS" dados/contas.dat saida/csharp.dat >/dev/null 2>&1

        # ESTA e a prova do projeto.
        if cmp -s saida/cobol.dat saida/csharp.dat; then
            passa 'C# com decimal: IDÊNTICO ao COBOL, byte a byte'
        else
            falha 'C# divergiu do COBOL'
            diff saida/cobol.dat saida/csharp.dat | head -6 | sed 's/^/        /'
        fi

        # E esta e a previsao que a suite EXIGE que se cumpra.
        dotnet "$DLL_CS" --double dados/contas.dat saida/double.dat >/dev/null 2>&1
        if cmp -s saida/cobol.dat saida/double.dat; then
            falha 'C# com double NÃO divergiu: os casos de borda sumiram dos dados'
        else
            n=$(diff saida/cobol.dat saida/double.dat | grep -c '^<')
            passa "C# com double diverge em $n registro(s), como previsto"
            diff saida/cobol.dat saida/double.dat \
                | grep -E '^[<>]' | head -4 | sed 's/^/        /'
        fi
    fi

    # --- VB.NET -----------------------------------------------------------
    if dotnet build vbnet -c Release -v q --nologo >/dev/null 2>&1; then
        passa 'o VB.NET compila com Option Strict e Explicit ligados'
    else
        falha 'o VB.NET não compila'
    fi

    DLL_VB=$(find vbnet/bin -name 'juros-vb.dll' 2>/dev/null | head -1)
    if [ -n "$DLL_VB" ]; then
        dotnet "$DLL_VB" dados/contas.dat saida/vbnet.dat >/dev/null 2>&1
        if cmp -s saida/cobol.dat saida/vbnet.dat; then
            passa 'VB.NET: IDÊNTICO ao COBOL, byte a byte'
        else
            falha 'VB.NET divergiu do COBOL'
            diff saida/cobol.dat saida/vbnet.dat | head -6 | sed 's/^/        /'
        fi
    fi
fi

# ---------------------------------------------------------------------------
secao 'pascal/ — o cliente desktop, e o mesmo par de tipos'

if ! tem fpc; then
    pula 'fpc ausente: sudo apt-get install fp-compiler'
elif [ ! -s saida/cobol.dat ]; then
    pula 'sem o relatório do COBOL não há o que comparar'
else
    # `-Sewn`: aviso vira erro, mesma politica do C# e do VB.NET.
    saida_pas=$(fpc -O2 -Mobjfpc -Sewn -vw -obin_juros pascal/juros.pas 2>&1 \
        | grep -E 'Warning|Error|Fatal')

    if [ -z "$saida_pas" ] && [ -x pascal/bin_juros ]; then
        passa 'o Object Pascal compila com aviso tratado como erro'
    else
        falha 'o Object Pascal não compila limpo'
        printf '%s\n' "$saida_pas" | head -4 | sed 's/^/        /'
    fi

    if [ -x pascal/bin_juros ]; then
        ./pascal/bin_juros dados/contas.dat saida/pascal.dat >/dev/null 2>&1
        if cmp -s saida/cobol.dat saida/pascal.dat; then
            passa 'Object Pascal com Currency: IDÊNTICO ao COBOL, byte a byte'
        else
            falha 'Object Pascal divergiu do COBOL'
            diff saida/cobol.dat saida/pascal.dat | head -6 | sed 's/^/        /'
        fi

        ./pascal/bin_juros --double dados/contas.dat saida/pascal_double.dat \
            >/dev/null 2>&1
        if cmp -s saida/cobol.dat saida/pascal_double.dat; then
            falha 'Object Pascal com Double NÃO divergiu'
        else
            n=$(diff saida/cobol.dat saida/pascal_double.dat | grep -c '^<')
            passa "Object Pascal com Double diverge em $n registro(s)"
        fi

        # A CONFIRMACAO CRUZADA que fecha a tese do projeto.
        #
        # Se o erro fosse da linguagem, dois `double` de linguagens diferentes
        # errariam de formas diferentes. Eles erram IDENTICAMENTE -- o defeito
        # e do TIPO, e nao de quem o usa.
        if [ -s saida/double.dat ] && [ -s saida/pascal_double.dat ]; then
            if cmp -s saida/double.dat saida/pascal_double.dat; then
                passa 'o Double do Pascal e o do C# erram IDENTICAMENTE: é o tipo'
            else
                falha 'os dois Double divergem entre si: o erro não é só do tipo'
                diff saida/double.dat saida/pascal_double.dat | head -4 \
                    | sed 's/^/        /'
            fi
        fi
    fi

    # Os divisores do caminho Double precisam ter TIPO DECLARADO.
    #
    # Com literal, o FPC avalia `Integer / 10000.0` em precisao SIMPLES -- erro
    # relativo de 4,7e-08, cinco ordens pior que Double. E a primeira versao
    # deste programa concordava com o COBOL POR ACIDENTE por causa disso: o
    # erro de precisao empurrou o valor para o outro lado do meio centavo, e
    # dois defeitos se cancelaram.
    #
    # Medido por `pascal/sonda_precisao.pas`, que fica no repositorio.
    # A verificacao distingue CODIGO de COMENTARIO, e a primeira versao nao
    # distinguia: ela usava `grep -qE 'Taxa / 10000\.0'` e FALHOU, porque o
    # proprio comentario do juros.pas cita essa expressao para explicar por
    # que nao a usa.
    #
    # Foi a QUARTA vez que esse padrao apareceu nesta sessao -- antes com
    # `Option VBASupport` no p12, com `methodsFor:` no p14, e com o separador
    # de chunk tambem no p14. Um teste sobre CODIGO precisa saber onde o
    # codigo termina, e grep nao sabe.
    if python3 - <<'PY'
import io
import sys

texto = io.open('pascal/juros.pas', encoding='utf-8').read()

# Remove comentarios de chave e de barra-barra, rastreando o estado.
fora = []
dentro = False
i = 0
while i < len(texto):
    if dentro:
        if texto[i] == '}':
            dentro = False
        i += 1
        continue
    if texto[i] == '{':
        dentro = True
        i += 1
        continue
    if texto.startswith('//', i):
        fim = texto.find('\n', i)
        i = len(texto) if fim < 0 else fim
        continue
    fora.append(texto[i])
    i += 1

codigo = ''.join(fora)

problemas = []
if 'DIVISOR_TAXA: Double' not in codigo:
    problemas.append('a constante DIVISOR_TAXA com tipo Double nao esta no codigo')

# REGRA, e nao memoria de um defeito.
#
# A versao anterior deste teste procurava a string exata `Taxa / 10000.0`.
# Ela passou enquanto um SEGUNDO divisor literal -- o `/ 100.0` da leitura do
# saldo -- continuava no codigo, fazendo a divisao em Single. O defeito so
# apareceu quando a conta 00000015 (doze digitos significativos) entrou no
# conjunto: o saldo 9876543210,99 saia como 9876543488,00, que e esse valor
# em float32.
#
# Um teste que procura a string de um bug conhecido nao protege contra o
# proximo. Este procura o PADRAO: qualquer literal real usado como divisor.
import re
for m in re.finditer(r'/\s*(\d+\.\d+)', codigo):
    problemas.append(
        'divisor LITERAL `/ %s`: o FPC avalia em Single. Declare uma '
        'constante com tipo Double.' % m.group(1))

# O limite desta checagem, dito em vez de escondido: ela so pega literal como
# DIVISOR. Um literal real somado ou multiplicado tambem pode cair em Single,
# e distinguir isso exigiria saber o tipo do outro operando -- o que pede um
# analisador de verdade, nao uma varredura de texto. O divisor e o caso que
# ja mordeu DUAS vezes neste arquivo, e e o que esta coberto.

for p in problemas:
    print('        ' + p, file=sys.stderr)

sys.exit(1 if problemas else 0)
PY
    then
        passa 'os divisores têm tipo Double declarado (com literal o FPC usa Single)'
    else
        falha 'o caminho Double voltou a usar divisor literal'
    fi

    # E a sonda que mediu isso tem de continuar rodando: ela e a evidencia da
    # afirmacao acima, e uma evidencia que nao executa envelhece em silencio.
    if fpc -O2 -Mobjfpc -obin_sonda pascal/sonda_precisao.pas >/dev/null 2>&1 \
       && ./pascal/bin_sonda 2>/dev/null \
            | grep -q 'NAO foi avaliada em Double'; then
        passa 'a sonda confirma: literal real é avaliado em Single pelo FPC'
    else
        falha 'a sonda de precisão não reproduz o achado'
    fi
fi

# ---------------------------------------------------------------------------
secao 'algol68/ — a linguagem SEM tipo decimal, e a prova de que aqui não precisa'

# Algol 68 (1968) nao tem tipo decimal: nem PACKED-DECIMAL, nem DECIMAL, nem
# escala arbitraria. Tem INT e REAL. Isso faz dela o caso puro da tese do
# projeto -- e, de quebra, o lugar onde a tese ganhou um limite medido.
if ! command -v a68g >/dev/null 2>&1; then
    pula 'a68g ausente (sudo apt-get install --no-install-recommends algol68g)'
else
    if ./algol68/juros.sh dados/contas.dat saida/algol68.dat 2>build/a68.err; then
        if cmp -s saida/cobol.dat saida/algol68.dat; then
            passa 'o lote em Algol 68, em centavos com INT, é idêntico ao COBOL'
        else
            falha 'o Algol 68 divergiu do COBOL'
            diff saida/cobol.dat saida/algol68.dat | head -6 | sed 's/^/        /'
        fi
    else
        falha 'o a68g falhou'
        head -8 build/a68.err | sed 's/^/        /'
    fi

    # NAO ha variante em REAL aqui, e a ausencia e deliberada.
    #
    # Eu escrevi uma, esperando que divergisse como saida/double.dat. Ela NAO
    # divergiu -- nem no corpus, nem em entradas feitas para estourar a
    # mantissa, nem nos casos de meio exato. E nao por acaso: e impossivel,
    # por duas razoes que se demonstram (ver algol68/por_que_centavos.a68).
    #
    # Um teste que passa sem poder falhar e pior que teste nenhum, entao ela
    # foi removida. O que ficou e a MEDICAO do erro de ponto flutuante onde
    # ele de fato existe.
    saida_pq=$(timeout 120 a68g algol68/por_que_centavos.a68 2>&1); ret=$?
    if [ $ret -ne 0 ]; then
        falha 'a demonstração dos centavos falhou'
        printf '%s
' "$saida_pq" | head -6 | sed 's/^/        /'
    elif printf '%s' "$saida_pq" | grep -q 'acc = 1,0? NAO'       && printf '%s' "$saida_pq" | grep -q 'impresso:  1.00000000000000000'       && printf '%s' "$saida_pq" | grep -q 'c = 100?   sim'; then
        printf '%s
' "$saida_pq" | grep -E 'impresso|acc = |diferenca|c = '             | sed 's/^/        /'
        passa 'somar 0,01 cem vezes IMPRIME 1,00 e não É 1,0; em centavos é exato'
    else
        falha 'a demonstração não mostrou o que afirma'
        printf '%s
' "$saida_pq" | head -8 | sed 's/^/        /'
    fi
fi

secao 'as decisões que a regra fixou'

# Cada uma destas confere um CASO DE BORDA no relatorio, e nao a media. Sao os
# lugares onde migracao de legado falha, e onde teste de caminho feliz nao
# olha.
if [ -s saida/cobol.dat ]; then
    # Conta 3: juros de exatamente meio centavo -> sobe (away from zero).
    if grep -q '^00000003+000000000120+00000000100000000' saida/cobol.dat; then
        passa 'meio centavo exato arredonda PARA CIMA (0,005 → 0,01)'
    else
        falha 'o arredondamento de meio centavo mudou'
        grep '^00000003' saida/cobol.dat | sed 's/^/        /'
    fi

    # Conta 7 (999,99) paga tarifa ALTA; conta 8 (1000,00) paga BAIXA.
    if grep -q '^00000007.*0001500' saida/cobol.dat \
       && grep -q '^00000008.*0000500' saida/cobol.dat; then
        passa 'a faixa de 1000,00 usa < estrito: 999,99 paga 15, 1000,00 paga 5'
    else
        falha 'a fronteira da faixa de tarifa mudou'
    fi

    # Conta 6: saldo negativo -> sinal separado, e juros negativos.
    if grep -q '^00000006-000000120000-00000125' saida/cobol.dat; then
        passa 'saldo negativo dá juros negativos, com sinal separado'
    else
        falha 'o tratamento de saldo negativo mudou'
    fi

    # Contas 11 e 12: tarifa do tipo I presa no minimo e no maximo.
    if grep -q '^00000011.*0000200' saida/cobol.dat \
       && grep -q '^00000012.*0005000' saida/cobol.dat; then
        passa 'a tarifa do tipo I respeita o mínimo de 2,00 e o máximo de 50,00'
    else
        falha 'os limites da tarifa do tipo I mudaram'
    fi
fi

# ---------------------------------------------------------------------------
secao 'bc/ — precisão arbitrária, e nenhum modo de arredondamento para herdar'

# O bc entra como o quinto modelo aritmetico do projeto, e o unico com
# `scale` explicito e precisao arbitraria.
#
# O que o torna interessante aqui nao e a precisao: e a AUSENCIA. O bc nao tem
# `round()`, nao tem modo de arredondamento, nao tem nada para escolher errado
# sem perceber. A divisao trunca em direcao a zero -- medido, `-7/2` da `-3` --
# e so.
#
# O COBOL traz `ROUNDED` (meio para longe de zero) de berco; o C# traz
# `Math.Round` (meio para o PAR) de berco, e essa diferenca e a primeira coisa
# que quebra numa migracao de COBOL para .NET. No bc a regra e sete linhas que
# alguem escreveu de proposito.
#
# E o bc nao tem STRING: `x = "abc"` responde `syntax error`. Por isso o shell
# recorta o registro e o bc calcula -- que e como o bc aparece em scripts de
# producao ha quarenta anos, e nao um contorno.
if ! tem bc; then
    pula 'bc ausente: sudo apt-get install bc'
elif [ ! -s saida/cobol.dat ]; then
    pula 'sem o relatório do COBOL não há o que comparar'
else
    if ./bc/juros.sh dados/contas.dat > saida/bc.dat 2>build/bc.err; then
        passa 'o bc processa o arquivo inteiro'
    else
        falha 'o bc falhou'
        head -4 build/bc.err | sed 's/^/        /'
    fi

    if [ -s saida/bc.dat ]; then
        if cmp -s saida/cobol.dat saida/bc.dat; then
            passa 'bc == COBOL, byte a byte'
        else
            falha 'bc e COBOL divergem'
            diff saida/cobol.dat saida/bc.dat | head -6 | sed 's/^/        /'
        fi

        larg=$(awk '{print length}' saida/bc.dat | sort -u | tr '\n' ' ')
        if [ "$(printf '%s' "$larg" | tr -d ' ')" = "52" ]; then
            passa 'todo registro do bc tem 52 caracteres'
        else
            falha "larguras na saída do bc: $larg"
        fi
    fi

    # AS DUAS MUTACOES. Sem elas, o verde acima e compativel com "o bc acertou
    # por acaso", e a afirmacao de que a regra PRECISA ser escrita a mao nao se
    # sustenta.
    #
    # Elas nao sao a mesma prova em dobro -- cada uma responde uma pergunta
    # diferente, e isso ficou claro depois que a primeira versao deste passo
    # provou a afirmacao errada: eu mutei a truncagem e esperava que quebrasse
    # a conta de EMPATE, mas truncar difere de arredondar em qualquer fracao a
    # partir de meio, e quebrou seis contas. A guarda me pegou.
    #
    #   trunca  -> "nao arredondar nao passa": o erro mais facil em bc, ja que
    #              a divisao parece arredondar sozinha. Quebra MUITAS contas.
    #   par     -> "o MODO importa": acerta tudo em que a fracao nao e
    #              exatamente meio, e erra SO no empate. E o padrao do C#.
    if [ ! -r bc/arred_trunca.bc ] || [ ! -r bc/arred_par.bc ]; then
        falha 'faltam as variantes de arredondamento — o passo não provaria nada'
    else
        ./bc/juros.sh dados/contas.dat bc/arred_trunca.bc > build/bc_trunca.dat 2>/dev/null
        n=$(diff saida/cobol.dat build/bc_trunca.dat 2>/dev/null | grep -c '^<')
        if [ "$n" -ge 2 ]; then
            passa "truncar em vez de arredondar quebra $n contas"
        else
            falha "truncar quebrou só $n conta(s) — esperava várias"
        fi

        ./bc/juros.sh dados/contas.dat bc/arred_par.bc > build/bc_par.dat 2>/dev/null
        quais=$(diff saida/cobol.dat build/bc_par.dat 2>/dev/null \
                | grep '^<' | cut -c3-10 | sort -u | tr '\n' ' ')
        quais="${quais% }"
        if [ "$quais" = "00000003" ]; then
            passa 'meio-para-o-PAR (o padrão do C#) erra SÓ na conta 00000003'
            echo '        e e o caso que o FORMATO.md declara como meio centavo exato:'
            echo '        os juros caem de 0,01 para 0,00 porque zero e par.'
            echo '        Um conjunto de dados sem empate nao notaria a diferenca --'
            echo '        que e exatamente como essa migracao quebra em producao.'
        elif [ -z "$quais" ]; then
            falha 'meio-para-o-PAR concordou com o COBOL — o caso de empate não está sendo exercido'
        else
            falha "meio-para-o-PAR errou em contas inesperadas: $quais"
            echo '        A conta 00000003 deveria ser a única: é o empate declarado.'
        fi
    fi
fi
# ---------------------------------------------------------------------------
secao 'rexx/ — a linguagem de script do mainframe, e o decimal que ela traz de berço'

if ! tem rexx; then
    pula 'rexx ausente: sudo apt-get install regina-rexx'
elif [ ! -s saida/cobol.dat ]; then
    pula 'sem o relatório do COBOL não há o que comparar'
else
    # `./` é obrigatório: o Regina NÃO procura o programa no diretório
    # corrente. `rexx rexx/juros.rexx` responde "Program was not found".
    if rexx ./rexx/juros.rexx dados/contas.dat saida/rexx.dat >/dev/null 2>&1; then
        if cmp -s saida/cobol.dat saida/rexx.dat; then
            passa 'REXX com NUMERIC DIGITS 25: IDÊNTICO ao COBOL, byte a byte'
        else
            falha 'REXX divergiu do COBOL'
            diff saida/cobol.dat saida/rexx.dat | head -6 | sed 's/^/        /'
        fi
    else
        falha 'o REXX não executou'
    fi

    # A PROVA DE MUTACAO do digits.
    #
    # O arquivo declara `numeric digits 25` na primeira linha executável, e a
    # justificativa é que o padrão de 9 não basta para um saldo de 12 dígitos
    # significativos. Isso é uma AFIRMAÇÃO, e afirmação não é prova.
    #
    # Este passo gera a mesma implementação com o padrão e EXIGE que ela
    # falhe. Se um dia ela passar, ou o conjunto de dados perdeu a conta
    # 00000015, ou o REXX mudou — e nos dois casos o comentário virou
    # mentira.
    d9="${TMPDIR:-/tmp}/juros_digits9.rexx"
    sed 's/^numeric digits 25/numeric digits 9/' rexx/juros.rexx > "$d9"
    rexx "$d9" dados/contas.dat "${TMPDIR:-/tmp}/rexx_d9.dat" >/dev/null 2>&1
    if cmp -s saida/cobol.dat "${TMPDIR:-/tmp}/rexx_d9.dat"; then
        falha 'o REXX com DIGITS 9 (padrão) NÃO divergiu — o digits 25 não está provado'
    else
        passa 'o REXX com DIGITS 9 (padrão) falha: o `numeric digits 25` é necessário'
    fi

    # E que a falha seja AUDÍVEL. A primeira versão deste arquivo escrevia os
    # erros com `lineout 'STDERR'`, que no Regina cria um ARQUIVO chamado
    # STDERR — saída 1 e nenhuma mensagem.
    msg=$(rexx "$d9" dados/contas.dat "${TMPDIR:-/tmp}/rexx_d9.dat" 2>&1 >/dev/null | head -1)
    if [ -n "$msg" ]; then
        passa "a falha do DIGITS 9 diz o motivo: ${msg}"
    else
        falha 'o REXX falhou em silêncio — a mensagem não chegou ao stderr'
    fi

    # E que não tenha deixado lixo. `lineout` num nome que não é pseudo-fluxo
    # cria o arquivo sem avisar, e `PROCEDURE` sem `EXPOSE` transforma uma
    # variável não exposta no próprio nome — foi assim que apareceram um
    # `STDERR` e um `ERRO` neste diretório.
    if [ -e STDERR ] || [ -e ERRO ]; then
        falha 'o REXX deixou arquivo de lixo (STDERR ou ERRO) no diretório'
        rm -f STDERR ERRO
    else
        passa 'o REXX não deixou arquivo de lixo no diretório'
    fi
fi

secao 'sql/ — NUMERIC exato, e o motor que não o tem'

if ! tem psql; then
    pula 'psql ausente: a implementação em SQL precisa do PostgreSQL'
    pula 'sql/juros.sql contra o COBOL'
elif ! sudo -n -u postgres psql -X -c 'SELECT 1' >/dev/null 2>&1; then
    pula 'PostgreSQL não responde (ou sem sudo sem senha)'
    pula 'sql/juros.sql contra o COBOL'
else
    # O retorno capturado ANTES de qualquer cano: medir `$?` depois de um
    # `| grep` mede o grep. Esse erro já apareceu três vezes neste portfólio.
    saida=$(bash sql/roda.sh postgres saida/sql.dat 2>&1); ret=$?

    if [ $ret -ne 0 ]; then
        falha "o runner do SQL falhou (retorno $ret)"
        printf '%s\n' "$saida" | sed 's/^/        /' | tail -4
    elif cmp -s saida/cobol.dat saida/sql.dat; then
        passa 'o SQL com NUMERIC dá a MESMA saída do COBOL, byte a byte'
    else
        falha 'o SQL divergiu do COBOL'
        diff saida/cobol.dat saida/sql.dat | head -6 | sed 's/^/        /'
    fi

    # A divergência do SQLite é ASSERÇÃO DE PREVISÃO, não tolerância.
    #
    # O `juros.sql` afirma, no cabeçalho, que o SQLite erra -- e por um motivo
    # específico: `NUMERIC` ali é AFINIDADE, não tipo, e `CAST('120' AS
    # NUMERIC)` vira `integer`, de forma que `120 / 100` trunca para `1` e
    # `1250 / 10000` dá `0`.
    #
    # Se um dia o SQLite passar a bater, essa afirmação ficou obsoleta e o
    # README está mentindo. Então o teste falha -- é o mesmo desenho do
    # `--double` do C# e do Pascal neste projeto.
    if ! tem sqlite3; then
        pula 'sqlite3 ausente: a divergência prevista não pode ser medida'
    else
        saida=$(bash sql/roda.sh sqlite saida/sql_real.dat 2>&1); ret=$?
        if [ $ret -ne 0 ]; then
            falha "o runner do SQLite falhou (retorno $ret)"
            printf '%s\n' "$saida" | sed 's/^/        /' | tail -4
        else
            # A contagem de linhas é conferida ANTES da comparação.
            #
            # Isto existe porque a primeira versão da carga do SQLite punha o
            # arquivo INTEIRO numa linha, silenciosamente: a saída tinha UMA
            # conta, o `diff` dizia "13 de 14 divergiram", e eu quase
            # registrei uma falha de carga como divergência numérica.
            n_sqlite=$(wc -l < saida/sql_real.dat)
            n_cobol=$(wc -l < saida/cobol.dat)
            if [ "$n_sqlite" != "$n_cobol" ]; then
                falha "o SQLite produziu $n_sqlite contas, o COBOL $n_cobol -- é falha de CARGA, não divergência numérica"
            else
                divergentes=$(diff saida/cobol.dat saida/sql_real.dat \
                              | grep -c '^<' || true)
                if [ "$divergentes" -ge 10 ]; then
                    passa "o SQLite erra $divergentes das $n_cobol contas: NUMERIC ali é afinidade, e a divisão trunca"
                elif [ "$divergentes" -eq 0 ]; then
                    falha 'o SQLite passou a BATER: o cabeçalho de juros.sql ficou obsoleto'
                else
                    falha "o SQLite errou só $divergentes de $n_cobol; o arquivo afirma erro em quase todas"
                fi
            fi
        fi
    fi
fi

printf '\n%s\n' '=============================================================='
if [ "$PULADO" -gt 0 ]; then
    printf '  %s passaram, %s falharam, %s pulado(s)\n' \
        "$(verde "$OK")" "$FALHOU" "$(cinza "$PULADO")"
else
    printf '  %s passaram, %s falharam\n' "$(verde "$OK")" "$FALHOU"
fi
printf '%s\n\n' '=============================================================='

[ "$FALHOU" -eq 0 ]
