/* juros.rexx - o mesmo lote bancario, em REXX.
 *
 *     rexx ./juros.rexx dados/contas.dat saida/rexx.dat
 *
 * ## Por que REXX neste projeto
 *
 * Porque e a linguagem de script do mainframe. Quem migra COBOL encontra
 * REXX no caminho -- ele e o que orquestra o JCL, o que faz o relatorio
 * rapido, o que alguem escreveu em 1992 e ninguem ousa tocar.
 *
 * E porque ele tem a propriedade que este projeto mede: ARITMETICA DECIMAL
 * DE PRECISAO ARBITRARIA, nativa, sem biblioteca. Nao e `double` com
 * cuidado; e decimal de verdade, como o COBOL.
 *
 * ## As quatro respostas de uma sonda, rodada antes deste arquivo
 *
 * 1. NUMERIC DIGITS PADRAO E 9, e o saldo tem 12 digitos significativos.
 *    Com o padrao:
 *
 *        9999999999.99 + 0.01   ==>   1.00000000E+10
 *
 *    Perde os centavos E muda para notacao exponencial -- o campo de saida
 *    viraria lixo, em silencio. Dai o `numeric digits 25` logo abaixo, que e
 *    a primeira instrucao executavel do programa.
 *
 * 2. FORMAT ARREDONDA MEIO PARA LONGE DE ZERO, que e exatamente o `ROUNDED`
 *    do COBOL:
 *
 *        format(0.005,,2)  = 0.01        format(-0.005,,2) = -0.01
 *        format(0.025,,2)  = 0.03        (meio-par daria 0.02)
 *
 *    Isto e uma VANTAGEM sobre o C#, e vale dizer com clareza: o C# arredonda
 *    meio-para-o-par por padrao e precisa de `MidpointRounding.AwayFromZero`
 *    explicito para bater com o COBOL. Em REXX o padrao JA e o do COBOL.
 *    Nao e sorte: as duas linguagens vem do mesmo mundo e do mesmo problema.
 *
 * 3. A divisao e decimal exata ate DIGITS casas:
 *
 *        1000.00 * 1250 / 10000 / 12 = 10.416666666666666667
 *
 *    Nenhum binario no caminho, entao nenhum 0,1 que nao se representa.
 *
 * 4. `rexx juros.rexx` NAO ACHA O ARQUIVO; `rexx ./juros.rexx` acha. O Regina
 *    nao procura no diretorio corrente. O roda.sh passa caminho absoluto.
 */

numeric digits 25

/* O nome do fluxo de erro.
 *
 * `call lineout 'STDERR', msg` NAO escreve no stderr: o Regina trata STDERR
 * como um NOME DE ARQUIVO comum e cria um arquivo chamado `STDERR` no
 * diretorio corrente. A mensagem vira lixo em disco, e o diagnostico some --
 * foi exatamente o que aconteceu aqui: a versao com `numeric digits 9`
 * saia com codigo 1 e NENHUMA mensagem, porque as quatro chamadas de erro
 * estavam gravando num arquivo.
 *
 * Uma falha sem mensagem e pior que uma falha: ela diz que algo deu errado e
 * esconde o que. O nome correto e o pseudo-fluxo `<stderr>`.
 *
* ## E `PROCEDURE` esconde TUDO, inclusive o nome do fluxo
 *
 * Em REXX, `PROCEDURE` sem `EXPOSE` isola o procedimento de TODAS as
 * variaveis do chamador. E uma variavel nao definida em REXX nao e erro:
 * ela vale o PROPRIO NOME em maiusculas.
 *
 * Entao `call lineout ERRO, msg` dentro de um `procedure` sem
 * `expose ERRO` escreve num arquivo chamado `ERRO`. Nao falha, nao avisa --
 * so cria o arquivo. Dois arquivos de lixo foram criados neste diretorio
 * antes disso ser notado: um `STDERR` e um `ERRO`.
 *
 * As duas armadilhas juntas sao a mesma licao: em REXX, escrever num lugar
 * errado e indistinguivel de escrever no lugar certo, ate alguem olhar o
 * diretorio.
 */
ERRO = '<stderr>'

parse arg entrada saida

if entrada = '' | saida = '' then do
    call lineout ERRO, 'uso: rexx ./juros.rexx ENTRADA.dat SAIDA.dat'
    exit 2
end

FAIXA_CORRENTE = 1000.00
TARIFA_ALTA    = 15.00
TARIFA_BAIXA   = 5.00
TARIFA_MIN     = 2.00
TARIFA_MAX     = 50.00

if stream(entrada, 'c', 'open read') \= 'READY:' then do
    call lineout ERRO, 'nao consegui abrir' entrada
    exit 1
end

/* 'replace' e obrigatorio: sem ele o LINEOUT ACRESCENTA ao arquivo que ja
   existir, e a segunda execucao sairia com o dobro dos registros -- um erro
   que passa no primeiro teste e falha no segundo. */
if stream(saida, 'c', 'open write replace') \= 'READY:' then do
    call lineout ERRO, 'nao consegui escrever em' saida
    exit 1
end

n = 0
do while lines(entrada) > 0
    linha = linein(entrada)
    if linha = '' then iterate
    if length(linha) \= 26 then do
        call lineout ERRO, 'registro com' length(linha) 'caracteres, esperava 26'
        exit 1
    end
    registro = Processa(linha)
    if registro = '' then exit 1
    call lineout saida, registro
    n = n + 1
end

call stream entrada, 'c', 'close'
call stream saida, 'c', 'close'
exit 0

/* ------------------------------------------------------------------ */

/* Le o campo de PONTO DECIMAL IMPLICITO.
 *
 * Os 12 digitos sao um inteiro; o ponto entra na divisao por 100, que em
 * REXX e exata. Nao existe o caminho "converter para real e esperar" que o
 * campo de `double` do projeto usa de proposito para divergir. */
LeValor: procedure
    parse arg digitos, sinal
    magnitude = strip(digitos, 'L', '0')
    if magnitude = '' then magnitude = 0
    v = magnitude / 100
    if sinal = '-' then v = -v
    return v

/* Arredonda a 2 casas, meio para LONGE de zero.
 *
 * E so `format(v,,2)`: a sonda mediu que esse E o modo do REXX, e que ele
 * coincide com o `ROUNDED` do COBOL. A funcao existe para que o nome diga a
 * regra, e para que trocar o modo seja uma linha e nao uma cacada. */
Arredonda: procedure
    parse arg v
    return format(v, , 2)

/* Formata como campo de largura fixa: digitos, sem ponto, zeros a esquerda,
 * sinal separado opcional.
 *
 * O `format(x,,0)` no fim NAO arredonda nada: `v` ja veio com 2 casas, entao
 * `v * 100` e inteiro exato e o format so remove o `.00` que a multiplicacao
 * deixa. Se arredondasse, seria a segunda decisao de arredondamento do
 * programa -- e duas decisoes no mesmo valor e como se introduz um centavo
 * de diferenca. */
Formata: procedure expose ERRO
    parse arg v, digitos, comsinal
    q = format(v, , 2)
    escalado = format(abs(q) * 100, , 0)

    if verify(escalado, '0123456789') \= 0 then do
        call lineout ERRO, 'valor nao numerico apos formatar:' escalado
        return ''
    end
    if length(escalado) > digitos then do
        call lineout ERRO, v 'nao cabe em' digitos 'digitos'
        return ''
    end

    corpo = right(escalado, digitos, '0')
    if comsinal \= 1 then return corpo
    if q < 0 then return '-'corpo
    return '+'corpo

Processa: procedure expose ERRO FAIXA_CORRENTE TARIFA_ALTA TARIFA_BAIXA,
                            TARIFA_MIN TARIFA_MAX
    parse arg linha

    numero = substr(linha,  1, 8)
    sinal  = substr(linha,  9, 1)
    saldo  = LeValor(substr(linha, 10, 12), sinal)
    taxa   = substr(linha, 22, 4)
    tipo   = substr(linha, 26, 1)

    juros = Arredonda(saldo * (taxa / 10000) / 12)

    select
        when tipo = 'C' then do
            /* `<` estrito, como no COBOL: saldo de exatamente 1000,00 cai na
               tarifa BAIXA. A conta 00000008 fixa essa decisao. */
            if saldo < FAIXA_CORRENTE then tarifa = TARIFA_ALTA
                                      else tarifa = TARIFA_BAIXA
        end
        when tipo = 'P' then tarifa = 0
        when tipo = 'I' then do
            if saldo > 0 then bruta = Arredonda(saldo * 1 / 1000)
                         else bruta = 0
            select
                when bruta < TARIFA_MIN then tarifa = TARIFA_MIN
                when bruta > TARIFA_MAX then tarifa = TARIFA_MAX
                otherwise                    tarifa = bruta
            end
        end
        otherwise do
            call lineout ERRO, 'tipo invalido na conta' numero':' tipo
            return ''
        end
    end

    novo = saldo + juros - tarifa

    a = Formata(saldo, 12, 1)
    b = Formata(juros,  9, 1)
    c = Formata(tarifa, 8, 0)
    d = Formata(novo,  12, 1)
    if a = '' | b = '' | c = '' | d = '' then return ''

    return numero || a || b || c || d
