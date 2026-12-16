#!/usr/bin/env bash
# Junta todos os testes num único arquivo para a CI.
#
# O `flutter test` compila cada arquivo de teste separadamente, e com centenas
# de arquivos a compilação domina o tempo (e o custo) da CI. Este script gera
# test/_ci_bundle_test.dart, que importa todos os *_test.dart e chama o main()
# de cada um dentro de um group com o nome do arquivo: uma compilação só, os
# mesmos testes, o mesmo relatório de cobertura.
#
# Uso: scripts/ci-bundle-tests.sh  (depois: flutter test test/_ci_bundle_test.dart),
# ou só `make test`, que faz os dois passos.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

out=test/_ci_bundle_test.dart
export LC_ALL=C

# Sem mapfile: o bash 3.2 do macOS não tem, e o script também roda no `make test`.
files=()
while IFS= read -r file; do
  files+=("$file")
done < <(find test -type f -name '*_test.dart' ! -path "$out" | sed 's#^test/##' | sort)
if [ "${#files[@]}" -eq 0 ]; then
  echo "Nenhum arquivo de teste encontrado." >&2
  exit 1
fi

# Arquivo com anotação de biblioteca (@Tags, @TestOn, @Timeout, @Skip) perderia
# a anotação dentro do pacote: melhor falhar do que mudar o comportamento.
annotated="$(cd test && grep -lE '^@(Tags|TestOn|Timeout|Skip|OnPlatform)\b' "${files[@]}" || true)"
if [ -n "$annotated" ]; then
  echo "Estes testes têm anotação de biblioteca e não podem ir no pacote:" >&2
  echo "$annotated" >&2
  exit 1
fi

{
  echo "// GERADO por scripts/ci-bundle-tests.sh. Não edite nem faça commit."
  echo "// ignore_for_file: directives_ordering"
  echo
  echo "import 'package:flutter_test/flutter_test.dart';"
  echo
  for i in "${!files[@]}"; do
    echo "import '${files[$i]}' as t$i;"
  done
  echo
  echo "void main() {"
  for i in "${!files[@]}"; do
    echo "  group('${files[$i]}', t$i.main);"
  done
  echo "}"
} > "$out"

echo "$out: ${#files[@]} arquivos de teste"
