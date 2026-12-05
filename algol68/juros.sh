#!/usr/bin/env bash
# juros.sh -- executa o lote em Algol 68 com a interface (entrada, saida).
#
#     ./algol68/juros.sh dados/contas.dat saida/algol68.dat
#
# (Nao ha variante `--real`: ver `algol68/por_que_centavos.a68` e o README --
# ela foi REMOVIDA por ser incapaz de divergir, e a prova de por que vale mais
# que o verde vazio que ela produzia.)
#
# ## Por que um involucro, e nao argumentos no programa
#
# O programa em Algol 68 le da entrada padrao e escreve na saida padrao, e e
# este script que redireciona. A alternativa seria abrir os arquivos dentro do
# programa com `establish`, e isso trocaria duas linhas de shell por um bloco
# de tratamento de erro de E/S que nao tem nada a ver com o assunto do projeto.
#
# As outras implementacoes recebem (entrada, saida) como argumentos, e esta
# interface e mantida aqui para que o verifica.sh chame todas do mesmo jeito.
set -u -o pipefail

AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROG="$AQUI/juros.a68"

entrada="${1:?uso: juros.sh <entrada> <saida>}"
saida="${2:?uso: juros.sh <entrada> <saida>}"

[ -r "$entrada" ] || { echo "nao consigo ler $entrada" >&2; exit 1; }
command -v a68g >/dev/null 2>&1 || { echo 'a68g ausente' >&2; exit 127; }

ERR="$(mktemp)"
trap 'rm -f "$ERR"' EXIT

# O `a68g` escreve avisos em stderr e os mistura com erros de execucao. O
# retorno e capturado ANTES de qualquer cano, porque medir `$?` depois de um
# `| grep` mede o grep -- erro que este portfolio ja cometeu tres vezes.
a68g "$PROG" < "$entrada" > "$saida" 2> "$ERR"
ret=$?

if [ $ret -ne 0 ]; then
    echo "o a68g falhou:" >&2
    head -12 "$ERR" >&2
    exit $ret
fi

# Aviso NAO e erro, mas tambem nao e silencio: um `tag not used` escondido
# costuma ser um laco ou uma variavel que nao faz o que se pensa.
if [ -s "$ERR" ]; then
    echo "o a68g avisou (saida gerada mesmo assim):" >&2
    head -6 "$ERR" >&2
fi
