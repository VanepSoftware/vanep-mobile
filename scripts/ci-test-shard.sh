#!/usr/bin/env bash
# Lista os arquivos de teste de uma parte (shard) da CI.
#
# O `flutter test` compila um arquivo de teste por vez, então com centenas de
# arquivos a compilação domina o tempo. O `--total-shards` nativo não ajuda:
# ele divide os casos de teste, mas cada parte ainda compila todos os arquivos.
# Aqui a divisão é por arquivo, e cada job só compila os seus.
#
# A divisão é gulosa pelo número de linhas (o maior arquivo vai para a parte
# mais leve), ordenada de forma estável: todos os jobs calculam a mesma
# divisão, e a união das partes cobre todos os arquivos, sem repetição.
#
# Uso: scripts/ci-test-shard.sh <índice a partir de 0> <total de partes>
set -euo pipefail

if [ "$#" -ne 2 ] || ! [[ $1 =~ ^[0-9]+$ && $2 =~ ^[1-9][0-9]*$ ]] || [ "$1" -ge "$2" ]; then
  echo "uso: $0 <índice> <total>  (0 <= índice < total)" >&2
  exit 2
fi

cd "$(git rev-parse --show-toplevel)"

export LC_ALL=C
find test -type f -name '*_test.dart' -print0 \
  | xargs -0 wc -l \
  | awk '$2 != "total" { print $1 "\t" $2 }' \
  | sort -t "$(printf '\t')" -k1,1nr -k2,2 \
  | awk -F '\t' -v idx="$1" -v total="$2" '
      {
        best = 0
        for (i = 1; i < total; i++) if (load[i] < load[best]) best = i
        load[best] += $1
        if (best == idx) print $2
      }'
