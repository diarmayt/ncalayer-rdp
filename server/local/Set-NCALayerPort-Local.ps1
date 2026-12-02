# Вариант без Chrome Web Store (закрытый контур).
# Скрипт создаёт в профиле пользователя распакованное расширение с портом текущей сессии.
# Расширение один раз подключается вручную: chrome://extensions → «Режим разработчика» →
# «Загрузить распакованное расширение» → %LOCALAPPDATA%\NCALayerExt.
# При следующих входах скрипт сам обновляет порт в redirect.js.

Start-Sleep -Seconds 3
$sessionId = (Get-Process -Id $PID).SessionId
$port = 13580 + ($sessionId % 99)

# 1. Переменные для 1С и NCALayer (SESSIONNAME нужен, если скрипт запущен не из explorer.exe)
[Environment]::SetEnvironmentVariable("NCALAYERPORT", "$port", "User")
$env:NCALAYERPORT = "$port"
if (-not $env:SESSIONNAME) {
    $env:SESSIONNAME = "RDP-Tcp#$sessionId"
}

# 2. Создаём/обновляем локальное расширение с актуальным портом
$extDir = Join-Path $env:LOCALAPPDATA "NCALayerExt"
New-Item -ItemType Directory -Path $extDir -Force | Out-Null

$manifest = '{"manifest_version":3,"name":"NCALayer RDP Port (local)","version":"1.0","content_scripts":[{"matches":["<all_urls>"],"js":["redirect.js"],"run_at":"document_start","world":"MAIN","all_frames":true}]}'

$redirectJs = @"
(function() {
  const targetPort = $port;
  const OrigWebSocket = window.WebSocket;
  window.WebSocket = function(url, protocols) {
    if (typeof url === "string") {
      url = url.replace("127.0.0.1:13579", "127.0.0.1:" + targetPort)
               .replace("localhost:13579", "localhost:" + targetPort);
    }
    return protocols !== undefined ? new OrigWebSocket(url, protocols) : new OrigWebSocket(url);
  };
  window.WebSocket.prototype = OrigWebSocket.prototype;
  window.WebSocket.CONNECTING = OrigWebSocket.CONNECTING;
  window.WebSocket.OPEN = OrigWebSocket.OPEN;
  window.WebSocket.CLOSING = OrigWebSocket.CLOSING;
  window.WebSocket.CLOSED = OrigWebSocket.CLOSED;
})();
"@

Set-Content -Path (Join-Path $extDir "manifest.json") -Value $manifest -Encoding UTF8
Set-Content -Path (Join-Path $extDir "redirect.js") -Value $redirectJs -Encoding UTF8

# 3. Перезапускаем NCALayer только в текущей сессии
Get-Process -Name "NCALayer", "javaw" -ErrorAction SilentlyContinue |
    Where-Object { $_.SessionId -eq $sessionId } |
    Stop-Process -Force
Start-Sleep -Seconds 1
Start-Process "C:\Program Files\NCALayer\NCALayer.exe"
