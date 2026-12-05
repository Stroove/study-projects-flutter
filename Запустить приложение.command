#!/bin/zsh
set -e
cd "${0:A:h}"
export PATH="/opt/homebrew/bin:$PATH"
export ANDROID_HOME="$HOME/Library/Android/sdk"
export JAVA_HOME='/Applications/Android Studio.app/Contents/jbr/Contents/Home'
export PATH="$ANDROID_HOME/platform-tools:$PATH"
mkdir -p server/data
if [[ ! -d server/node_modules/firebase-admin ]]; then
  npm ci --prefix server
fi

# Сервер остаётся доступен, пока приложение запущено в эмуляторе.
if ! curl --silent --fail http://127.0.0.1:8080/health | /usr/bin/grep -q '"service":"study-projects"' ; then
  /opt/homebrew/bin/node server/server.mjs >> server/data/server.log 2>&1 &
  for attempt in {1..20}; do
    if curl --silent --fail http://127.0.0.1:8080/health | /usr/bin/grep -q '"service":"study-projects"'; then break; fi
    sleep 1
  done
fi
if ! curl --silent --fail http://127.0.0.1:8080/health | /usr/bin/grep -q '"service":"study-projects"'; then
  print 'Сервер не запустился. Проверьте server/data/server.log.'
  exit 1
fi

# Используем уже открытый учебный эмулятор, если он доступен.
device='emulator-5554'
if ! adb -s "$device" emu avd name 2>/dev/null | /usr/bin/grep -q '^Study_Projects'; then
  device='emulator-5580'
  if ! adb -s "$device" get-state >/dev/null 2>&1; then
    "$ANDROID_HOME/emulator/emulator" -avd Study_Projects -port 5580 -no-boot-anim -no-snapshot-load -no-snapshot-save -gpu swiftshader -feature -Vulkan -dns-server 8.8.8.8,1.1.1.1 >> server/data/emulator.log 2>&1 &
  fi
fi
for attempt in {1..120}; do
  if [[ "$(adb -s "$device" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == '1' ]]; then
    flutter run -d "$device"
    exit $?
  fi
  sleep 1
done
print 'Эмулятор не загрузился. Повторите запуск или проверьте server/data/emulator.log.'
exit 1
