# NCALayer RDP Port

Неофициальное расширение Chrome, которое позволяет нескольким пользователям одновременно подписывать документы ЭЦП через NCALayer на одном терминальном сервере Windows (RDP / RDS).

> Проект не связан с НУЦ РК и разработчиками NCALayer.

## Проблема

NCALayer принимает подключения браузера на фиксированном адресе `127.0.0.1:13579`. На терминальном сервере этот адрес общий для всех RDP-сессий, поэтому NCALayer запускается только у первого вошедшего пользователя. У остальных он падает с ошибкой

```
java.net.BindException: Address already in use
```

и подписание на eGov, в ИС ЭСФ, в кабинете налогоплательщика и на госзакупках не работает.

## Как работает решение

1. При входе пользователя на сервер скрипт назначает его RDP-сессии отдельный порт и запускает NCALayer на этом порту.
2. Тот же скрипт записывает номер порта в политику Chrome для расширения (managed storage).
3. Расширение на сайтах госпорталов перенаправляет WebSocket-подключение с `127.0.0.1:13579` на порт текущей сессии.

Сайты продолжают обращаться к стандартному порту и ничего не знают о подмене.

## Установка

### 1. Установить расширение всем пользователям сервера

Через политику Chrome `ExtensionInstallForcelist` (GPO) или реестром, файл [`policy/install-forcelist.reg`](policy/install-forcelist.reg):

```
[HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Google\Chrome\ExtensionInstallForcelist]
"1"="bccnkkmfhoigmkfpdgailfgcooamenea;https://clients2.google.com/service/update2/crx"
```

Если значение `"1"` уже занято другим расширением, возьмите следующий свободный номер.

Расширение в Chrome Web Store: https://chromewebstore.google.com/detail/bccnkkmfhoigmkfpdgailfgcooamenea

### 2. Передать порт сессии в расширение

Порт хранится в политике расширения, в разделе реестра пользователя:

```
HKEY_CURRENT_USER\Software\Policies\Google\Chrome\3rdparty\extensions\bccnkkmfhoigmkfpdgailfgcooamenea\policy
  port  (REG_DWORD) = порт NCALayer этой сессии
```

Пример: [`policy/session-port.example.reg`](policy/session-port.example.reg) (порт 13580). На сервере это значение для каждой сессии записывает скрипт входа.

### 3. Проверить

- В сессии пользователя откройте `chrome://policy` и нажмите «Перезагрузить политики». В разделе расширения должно появиться значение `port`.
- Откройте страницу с подписанием: в DevTools → Network → WS видно подключение к `127.0.0.1:<порт сессии>`.

## Что внутри

| Файл | Назначение |
|---|---|
| `extension/manifest.json` | Manifest V3, единственное разрешение `storage` |
| `extension/schema.json` | Схема политики: одно поле `port` |
| `extension/bridge.js` | Читает порт из `chrome.storage.managed` и передаёт его странице |
| `extension/redirect.js` | Подменяет порт 13579 в адресе WebSocket |

Расширение работает только на доменах, перечисленных в `manifest.json`, ничего не собирает и никуда не отправляет.

Проверка без Web Store: `chrome://extensions` → «Режим разработчика» → «Загрузить распакованное расширение» → папка `extension`.

## Автор

[Systemic](https://itsupports.kz) — IT-аутсорсинг для бизнеса в Алматы. Настраиваем терминальные серверы, 1С и ЭЦП под ключ. Нужна помощь с внедрением: https://itsupports.kz

## English

Unofficial Chrome extension that lets several users run Kazakhstan's NCALayer digital-signature agent on one Windows terminal server. Each RDP session runs NCALayer on its own port; the port is delivered through Chrome managed policy, and on government portals the extension rewrites WebSocket connections from `127.0.0.1:13579` to the session's port. No user data is collected.

## Лицензия

[MIT](LICENSE)
