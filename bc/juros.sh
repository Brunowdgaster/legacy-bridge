#!/usr/bin/env bash
# juros.sh -- a mesma regra do FORMATO.md, com `bc` fazendo a aritmetica.
#
#     ./bc/juros.sh dados/contas.dat > saida/bc.dat
#
# ## O papel de bc neste projeto
#
# O p13 compara a MESMA regra de negocio em modelos aritmeticos diferentes. Ja
# ha quatro: o decimal empacotado do COBOL, o `decimal` do .NET, o
# `NUMERIC DIGITS` do REXX e o `Double` do Pascal. O `bc` entra como o quinto,
# e e o unico com PRECISAO ARBITRARIA e `scale` explicito.
#
# ## bc nao tem string, e isso nao e um contorno -- e o uso dele
#
# `x = "abc"` responde `syntax error`. O bc nao sabe recortar um registro de
# largura fixa, e nunca soube: ele e a calculadora que o shell CHAMA. Dividir
# assim -- shell recorta, bc calcula -- e exatamente como bc aparece em
# scripts de producao ha quarenta anos.
#
# Fingir que o bc faz o trabalho todo exigiria contorcoes que nenhum script
# real teria, e mediria a minha criatividade em vez da aritmetica dele.
#
# ## bc nao tem ARREDONDAMENTO, e e por isso que ele vale a pena aqui
#
# Nao ha `round()`. Nao ha modo de arredondamento para escolher errado.
# A divisao trunca em direcao a zero -- medido: `-7/2` da `-3` -- e so.
#
# O COBOL tem `ROUNDED`, que e meio-para-longe-de-zero por padrao. O C# tem
# `Math.Round`, que e meio-para-o-PAR por padrao, e essa diferenca e a
# primeira coisa que quebra numa migracao de COBOL para .NET.
#
# No bc a regra nao e um padrao que se herda sem perceber: ela e sete linhas
# de codigo que alguem escreveu. Um teste que passe aqui passa porque a regra
# esta escrita, e nao porque a linguagem concordou por acaso.
#
# ## Tudo em CENTAVOS, inteiros
#
# O arquivo e `9(10)V99`: ponto decimal implicito, so digitos. Ler como
# inteiro de centavos preserva isso. A unica divisao fracionaria da regra
# acontece uma vez, no calculo dos juros, e e arredondada na hora.
set -u -o pipefail

arquivo="${1:-dados/contas.dat}"
[ -r "$arquivo" ] || { echo "nao consigo ler $arquivo" >&2; exit 1; }

# O segundo argumento e a definicao de `arred()`, e tem um proposito declarado:
# a suite troca por `bc/arred_trunca.bc` e `bc/arred_par.bc` para PROVAR que a
# regra de arredondamento esta sendo exercida.
#
# Um teste que nunca viu a regra errada nao demonstrou que distingue a certa.
# Deixar isso explicito num argumento e melhor que esconder a troca num `sed`
# sobre o proprio script -- que foi a primeira tentativa, e ela mutava a linha
# certa provando a afirmacao errada.
arredondamento="${2:-$(dirname "$0")/arred.bc}"
[ -r "$arredondamento" ] || { echo "nao consigo ler $arredondamento" >&2; exit 1; }

# Sem isto o bc quebra numeros longos em varias linhas com uma barra
# invertida, e a leitura de volta sai errada. Nao aconteceu aqui -- os valores
# cabem -- mas depender de caber e o tipo de suposicao que este projeto evita.
export BC_LINE_LENGTH=0

# O programa do bc e montado uma vez e rodado uma vez. Chamar o bc por conta
# funcionaria, mas esconderia que ele e um interpretador e nao um comando de
# uma expressao so.
{
    echo 'scale = 20'
    cat "$arredondamento"
    cat <<'PRELUDIO'

/* juros em centavos = saldo_cent * taxa / 10000 / 12, arredondado uma vez.
   A ordem segue o FORMATO.md; em aritmetica exata ela nao muda o valor, e o
   arredondamento acontece so no fim -- como o COMPUTE ... ROUNDED do COBOL. */
define juros(saldo_cent, taxa) {
    return (arred(saldo_cent * taxa / 10000 / 12))
}

/* Tarifa em centavos, por tipo. O bc nao tem caractere, entao o tipo chega
   como numero: 1 = C corrente, 2 = P poupanca, 3 = I investimento. */
define tarifa(saldo_cent, tipo) {
    auto t
    if (tipo == 2) return (0)
    if (tipo == 1) {
        if (saldo_cent < 100000) return (1500)
        return (500)
    }
    /* I: 0,1 % do saldo, arredondado, preso entre 2,00 e 50,00. */
    t = arred(saldo_cent / 1000)
    if (t < 200) return (200)
    if (t > 5000) return (5000)
    return (t)
}
PRELUDIO

    while IFS= read -r linha; do
        [ -n "$linha" ] || continue
        sinal="${linha:8:1}"
        saldo="${linha:9:12}"
        taxa="${linha:21:4}"
        tipo="${linha:25:1}"

        # `10#` forca base 10: sem isso, `0000000500` com zeros a esquerda
        # seria lido como OCTAL pelo shell, e `08` daria erro de sintaxe.
        # E um defeito que so aparece em certos valores -- o pior tipo.
        saldo_cent=$((10#$saldo))
        [ "$sinal" = "-" ] && saldo_cent=$(( -saldo_cent ))

        case "$tipo" in
            C) t=1 ;;
            P) t=2 ;;
            I) t=3 ;;
            *) echo "tipo desconhecido '$tipo' na conta ${linha:0:8}" >&2; exit 1 ;;
        esac

        printf 'j = juros(%d, %d)\n' "$saldo_cent" "$((10#$taxa))"
        printf 't = tarifa(%d, %d)\n' "$saldo_cent" "$t"
        printf 'j\nt\n%d + j - t\n' "$saldo_cent"
    done < "$arquivo"
} | bc > /tmp_bc_saida.$$ 2>/tmp_bc_erro.$$ || {
    echo "o bc falhou:" >&2; cat /tmp_bc_erro.$$ >&2; rm -f /tmp_bc_saida.$$ /tmp_bc_erro.$$; exit 1
}

if [ -s /tmp_bc_erro.$$ ]; then
    echo "o bc reclamou:" >&2; cat /tmp_bc_erro.$$ >&2
    rm -f /tmp_bc_saida.$$ /tmp_bc_erro.$$; exit 1
fi

# Formata: o bc devolve inteiros com sinal; o registro quer sinal SEPARADO a
# esquerda e zeros a esquerda, que o bc nao sabe produzir.
formata() {  # $1 = valor com sinal, $2 = largura dos digitos
    local v="$1" w="$2" s='+'
    case "$v" in -*) s='-'; v="${v#-}" ;; esac
    printf '%s%0*d' "$s" "$w" "$v"
}

exec 3</tmp_bc_saida.$$
while IFS= read -r linha; do
    [ -n "$linha" ] || continue
    read -r juros <&3 || break
    read -r tarifa <&3 || break
    read -r novo   <&3 || break

    sinal="${linha:8:1}"
    saldo_cent=$((10#${linha:9:12}))
    [ "$sinal" = "-" ] && saldo_cent=$(( -saldo_cent ))

    printf '%s%s%s%08d%s\n' \
        "${linha:0:8}" \
        "$(formata "$saldo_cent" 12)" \
        "$(formata "$juros" 9)" \
        "$tarifa" \
        "$(formata "$novo" 12)"
done < "$arquivo"
exec 3<&-
rm -f /tmp_bc_saida.$$ /tmp_bc_erro.$$
