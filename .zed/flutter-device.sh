#!/usr/bin/env bash
# Seletor de device/emulador para Flutter (usado pelas tasks do Zed).
#
# Uso:
#   flutter-device.sh run [args do flutter run...]  # escolhe device/emulador e roda o app
#   flutter-device.sh emulator                      # escolhe um emulador e só liga
set -u
cd "$(dirname "$0")/.." || exit 1

MODE="${1:-run}"
shift || true

if [ -f .fvmrc ] && command -v fvm >/dev/null 2>&1; then
  FLUTTER=(fvm flutter)
else
  FLUTTER=(flutter)
fi
if ! command -v "${FLUTTER[0]}" >/dev/null 2>&1; then
  echo "Erro: '${FLUTTER[0]}' não encontrado no PATH."
  exit 1
fi

trim() { sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'; }

# adb (opcional): usado só para saber quais emuladores já estão ligados
ADB="$(command -v adb 2>/dev/null || true)"
if [ -z "$ADB" ]; then
  for root in "${ANDROID_HOME:-}" "${ANDROID_SDK_ROOT:-}" "$HOME/Android/Sdk" "$HOME/Library/Android/sdk"; do
    [ -n "$root" ] && [ -x "$root/platform-tools/adb" ] && ADB="$root/platform-tools/adb" && break
  done
fi

list_devices() { # imprime "nome|id" por linha
  "${FLUTTER[@]}" devices 2>/dev/null | grep ' • ' | while IFS='•' read -r name id _; do
    echo "$(echo "$name" | trim)|$(echo "$id" | trim)"
  done
}

UDID_RE='[0-9A-F]{8}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{12}'
list_ios_simulators() { # imprime "nome|udid" dos simuladores iOS desligados
  xcrun simctl list devices available 2>/dev/null |
    sed -nE "s/^ +(.*) \\(($UDID_RE)\\) \\(Shutdown\\).*/\\1|\\2/p"
}

boot_ios_simulator() { # liga o simulador, espera o boot e abre a janela
  local dev_dir app
  xcrun simctl bootstatus "$1" -b || return 1
  dev_dir="$(xcode-select -p)"
  # Xcode 27+: DeviceHub.app; anteriores: Simulator.app
  for app in "$(dirname "$dev_dir")/Applications/DeviceHub.app" "$dev_dir/Applications/Simulator.app"; do
    [ -d "$app" ] && { open -a "$app"; return; }
  done
  echo "Aviso: simulador ligado, mas não achei o app para mostrar a janela."
}

# Roda um comando em sessão própria: nohup não basta, pois o processo continua no
# grupo da task e morre com ela (e o macOS não tem o comando setsid).
detach() { # detach <log> <comando...>
  local log="$1"; shift
  perl -MPOSIX=setsid -e '
    pipe(my $r, my $w) or die;
    defined(my $pid = fork) or die "fork: $!";
    if ($pid) { close $w; sysread($r, my $ok, 1) or exit 1; exit 0 }
    close $r; setsid() or die "setsid: $!";
    syswrite($w, "1"); close $w;
    exec { $ARGV[0] } @ARGV or die "exec: $!";
  ' "$@" </dev/null >"$log" 2>&1
}

wait_android_boot() { # wait_android_boot <avd> <log>
  local serial name i
  echo "Aguardando o Android ligar (até 3 min)..."
  for i in $(seq 1 180); do
    for serial in $("$ADB" devices 2>/dev/null | awk '/^emulator-.*device$/ {print $1}'); do
      name="$("$ADB" -s "$serial" emu avd name 2>/dev/null | head -1 | tr -d '\r')"
      [ "$name" = "$1" ] || continue
      [ "$("$ADB" -s "$serial" shell getprop sys.boot_completed 2>/dev/null </dev/null | tr -d '\r')" = 1 ] && return 0
    done
    if [ "$i" -gt 5 ] && ! pgrep -f -- "-avd $1( |\$)" >/dev/null; then
      echo "Erro: o emulador fechou antes de ligar. Fim do log ($2):"
      tail -15 "$2"
      return 1
    fi
    sleep 1
  done
  echo "Erro: o Android não terminou de ligar a tempo. Veja o log: $2"
  return 1
}

echo "Buscando devices e emuladores..."
KINDS=(); VALS=(); LABELS=()
RUNNING_AVDS=" "

while IFS='|' read -r name id; do
  [ -z "$id" ] && continue
  if [ -n "$ADB" ] && [[ "$id" == emulator-* ]]; then
    avd="$("$ADB" -s "$id" emu avd name 2>/dev/null | head -1 | tr -d '\r')"
    if [ -n "$avd" ]; then
      RUNNING_AVDS="$RUNNING_AVDS$avd "
      name="emulador ${avd//_/ }" # o Flutter mostra o nome interno (sdk gphone...)
    fi
  fi
  KINDS+=(device); VALS+=("$id"); LABELS+=("[ligado]  $name ($id)")
done < <(list_devices)

while IFS='•' read -r id name _; do
  id="$(echo "$id" | trim)"; name="$(echo "$name" | trim)"
  [ -z "$id" ] && continue
  [[ "$RUNNING_AVDS" == *" $id "* ]] && continue
  # iOS: lista cada simulador (o Device Hub do Xcode 27 abre sem ligar nenhum)
  if [ "$id" = "apple_ios_simulator" ]; then
    while IFS='|' read -r sim_name udid; do
      [ -z "$udid" ] && continue
      KINDS+=(emulator); VALS+=("$udid"); LABELS+=("[desligado] simulador $sim_name")
    done < <(list_ios_simulators)
    continue
  fi
  KINDS+=(emulator); VALS+=("$id"); LABELS+=("[desligado] emulador $name")
done < <("${FLUTTER[@]}" emulators 2>/dev/null | grep ' • ' | grep -v '^Id ')

if [ "${#KINDS[@]}" -eq 0 ]; then
  echo "Nenhum device ligado nem emulador instalado."
  exit 1
fi

# No modo 'emulator' só interessam os emuladores desligados
echo
echo "Escolha:"
shown=()
for i in "${!KINDS[@]}"; do
  if [ "$MODE" = "emulator" ] && [ "${KINDS[$i]}" != "emulator" ]; then continue; fi
  shown+=("$i")
  echo "  ${#shown[@]}) ${LABELS[$i]}"
done
if [ "${#shown[@]}" -eq 0 ]; then
  echo "Nenhum emulador desligado disponível."
  exit 0
fi

read -rp "Número: " choice
if ! [[ "$choice" =~ ^[0-9]+$ ]] || [ "$choice" -lt 1 ] || [ "$choice" -gt "${#shown[@]}" ]; then
  echo "Opção inválida."
  exit 1
fi
idx="${shown[$((choice - 1))]}"
kind="${KINDS[$idx]}"
val="${VALS[$idx]}"

if [ "$kind" = "emulator" ] && [[ "$val" =~ ^$UDID_RE$ ]]; then
  echo "Ligando simulador iOS..."
  if ! boot_ios_simulator "$val"; then
    echo "Erro: não foi possível ligar ou abrir o simulador."
    exit 1
  fi
  if [ "$MODE" = "emulator" ]; then
    echo "Simulador ligado. Use a task de rodar."
    exit 0
  fi
elif [ "$kind" = "emulator" ]; then
  before=" $(list_devices | cut -d'|' -f2 | tr '\n' ' ')"
  echo "Ligando emulador $val..."
  log="${TMPDIR:-/tmp}/flutter-emulator-$val.log"
  # Desvincula o emulador da task do Zed (senão ele morre com ela).
  # Android: chama o binário do emulator direto.
  EMU=""
  for root in "${ANDROID_HOME:-}" "${ANDROID_SDK_ROOT:-}" "$HOME/Android/Sdk" "$HOME/Library/Android/sdk"; do
    [ -n "$root" ] && [ -x "$root/emulator/emulator" ] && EMU="$root/emulator/emulator" && break
  done
  if [ -n "$EMU" ] && "$EMU" -list-avds 2>/dev/null | grep -qx "$val"; then
    detach "$log" "$EMU" -avd "$val"
    if [ "$MODE" = "emulator" ] && [ -n "$ADB" ]; then
      wait_android_boot "$val" "$log" || exit 1
      echo "Emulador ligado. Use a task de rodar."
      exit 0
    fi
  else
    detach "$log" "${FLUTTER[@]}" emulators --launch "$val"
  fi

  if [ "$MODE" = "emulator" ]; then
    echo "Emulador iniciado. Quando terminar de ligar, use a task de rodar."
    exit 0
  fi

  echo "Aguardando o emulador aparecer como device (até 3 min)..."
  val=""
  for _ in $(seq 1 90); do
    sleep 2
    for did in $(list_devices | cut -d'|' -f2); do
      if [[ "$before" != *" $did "* ]]; then val="$did"; break 2; fi
    done
  done
  if [ -z "$val" ]; then
    echo "O emulador não apareceu a tempo. Veja o log: $log"
    exit 1
  fi
  echo "Device: $val"
elif [ "$MODE" = "emulator" ]; then
  echo "Já está ligado."
  exit 0
fi

# Android exige --flavor (FLAVOR=staging para o outro); iOS não tem schemes e não aceita.
FLAVOR_ARGS=()
if "${FLUTTER[@]}" devices 2>/dev/null | grep -F " $val " | grep -q "• android"; then
  [[ " $* " == *" --flavor"* ]] || FLAVOR_ARGS=(--flavor "${FLAVOR:-production}")
fi

exec "${FLUTTER[@]}" run -d "$val" ${FLAVOR_ARGS[@]+"${FLAVOR_ARGS[@]}"} "$@"
