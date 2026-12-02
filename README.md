# NCALayer RDP Port

Одновременная работа NCALayer у всех пользователей одного терминального сервера Windows (RDP / RDS): в 1С и на госпорталах в Chrome. PowerShell-скрипты для сервера и неофициальное расширение Chrome.

Пошаговая статья с пояснениями: https://itsupports.kz/ncalayer-rdp.html

> Проект не связан с НУЦ РК и разработчиками NCALayer.

## Проблема

NCALayer принимает подключения на фиксированном адресе `127.0.0.1:13579`. На терминальном сервере этот адрес общий для всех RDP-сессий, поэтому NCALayer нормально запускается только у первого вошедшего пользователя. У остальных в трее красный значок и ошибка

```
java.net.BindException: Address already in use: JVM_Bind
```

Проблема состоит из двух частей:

1. **Сам NCALayer.** Ему нужно выдать в каждой сессии свой порт. Для этого есть переменная среды `NCALAYERPORT`: NCALayer и 1С с поддержкой этой переменной переходят на указанный порт. Но NCALayer читает её, только если видит, что запущен в RDP-сессии (переменная `SESSIONNAME`).
2. **Сайты в браузере.** eGov, ИС ЭСФ, кабинет налогоплательщика и другие порталы всегда подключаются к `wss://127.0.0.1:13579`. Даже если NCALayer работает на другом порту, сайт его не найдёт.

## Как работает решение

- При входе пользователя скрипт `Set-NCALayerPort.ps1` вычисляет порт по номеру сессии: `13580 + (SessionId % 99)`, записывает его в `NCALAYERPORT` и перезапускает NCALayer только в этой сессии. 1С после этого работает сразу.
- Для браузера порт передаётся расширению, которое на сайтах госпорталов подменяет `127.0.0.1:13579` на порт текущей сессии.

Есть два варианта для браузера.

| | Вариант A: расширение из Chrome Web Store | Вариант B: локальное расширение |
|---|---|---|
| Установка в Chrome | автоматически всем через политику | вручную у каждого пользователя один раз |
| Передача порта | политика Chrome (`chrome.storage.managed`) | скрипт переписывает файл расширения |
| Режим разработчика | не нужен | нужен |
| Интернет | нужен для установки из магазина | не нужен, подходит для закрытого контура |

## Установка (общая часть)

1. **Уберите NCALayer из стандартного автозапуска**, иначе он успевает занять 13579 раньше скрипта. От администратора: [`server/Remove-NCALayerAutostart.ps1`](server/Remove-NCALayerAutostart.ps1). Личную автозагрузку пользователей (`shell:startup`) проверьте отдельно.
2. **Скопируйте скрипты** в `C:\Scripts`.
3. **Положите [`server/NCALayer_RDP.vbs`](server/NCALayer_RDP.vbs)** в общую автозагрузку `C:\ProgramData\Microsoft\Windows\Start Menu\Programs\StartUp`. Он скрыто запускает `C:\Scripts\Set-NCALayerPort.ps1` при входе любого пользователя.

## Вариант A: расширение из Chrome Web Store

Расширение NCALayer RDP Port: https://chromewebstore.google.com/detail/bccnkkmfhoigmkfpdgailfgcooamenea

1. **Установка всем пользователям.** Политика `ExtensionInstallForcelist` через GPO или реестр, файл [`policy/install-forcelist.reg`](policy/install-forcelist.reg):

   ```
   [HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Google\Chrome\ExtensionInstallForcelist]
   "1"="bccnkkmfhoigmkfpdgailfgcooamenea;https://clients2.google.com/service/update2/crx"
   ```

   Если значение `"1"` уже занято другим расширением, возьмите следующий свободный номер.

2. **Порт для расширения.** Скрипт [`server/Set-NCALayerPort.ps1`](server/Set-NCALayerPort.ps1) пишет порт сессии в политику расширения:

   ```
   HKEY_CURRENT_USER\Software\Policies\Google\Chrome\3rdparty\extensions\bccnkkmfhoigmkfpdgailfgcooamenea\policy
     port  (REG_DWORD) = порт NCALayer этой сессии
   ```

3. **Если пользователи не администраторы.** У обычного пользователя, как правило, нет прав на запись в `HKCU\Software\Policies`. Тогда порт записывает задача Планировщика от имени SYSTEM: скопируйте [`server/Set-ChromePolicyPort.ps1`](server/Set-ChromePolicyPort.ps1) в `C:\Scripts` и один раз от администратора выполните [`server/Register-PolicyTask.ps1`](server/Register-PolicyTask.ps1). Задача только пишет реестр и NCALayer не запускает, поэтому с автозагрузкой не конфликтует.

## Вариант B: локальное расширение (без Web Store)

Вместо `Set-NCALayerPort.ps1` используйте [`server/local/Set-NCALayerPort-Local.ps1`](server/local/Set-NCALayerPort-Local.ps1) (поправьте путь в `NCALayer_RDP.vbs`). Скрипт создаёт в профиле пользователя папку `%LOCALAPPDATA%\NCALayerExt` с расширением, где уже прописан порт сессии.

Один раз под каждым пользователем: `chrome://extensions` → «Режим разработчика» → «Загрузить распакованное расширение» → `%LOCALAPPDATA%\NCALayerExt`. При следующих входах скрипт сам обновляет порт. Автоматически подключить распакованное расширение Chrome не позволяет: параметр `--load-extension` в обычном Chrome больше не работает.

## Подводные камни (на что мы наткнулись)

- **Не запускайте скрипт из Планировщика заданий.** Задача не передаёт `SESSIONNAME`, NCALayer считает сессию локальной и снова идёт на 13579. А с двумя триггерами («при входе» и «при подключении к сеансу») скрипт срабатывает дважды, и две копии NCALayer дерутся за один порт. Запуск через VBS из общей автозагрузки идёт в контексте `explorer.exe`, и всё работает.
- **Гонка с автозапуском.** Если NCALayer остался в автозагрузке, он стартует раньше скрипта и занимает 13579. Отсюда пункт 1 установки и пауза 3 секунды в начале скрипта.
- **«Отказано в доступе» при перезапуске.** Если NCALayer в сессии пользователя когда-то запускали от администратора, обычный пользователь не может его завершить. Закройте такие процессы один раз от администратора.
- **Переподключение.** При отключении крестиком и повторном подключении `SessionId` не меняется, NCALayer продолжает работать на том же порту.

## Проверка

- `netstat -ano | findstr ":135 :136"` на сервере: у каждой сессии свой порт (13581, 13582, …).
- В 1С проверьте криптографическую библиотеку в настройках обмена ЭСФ: она должна подключиться к порту сессии.
- Вариант A: в `chrome://policy` нажмите «Перезагрузить политики», в разделе расширения должно быть значение `port`.
- Откройте eGov или ИС ЭСФ одновременно в двух сессиях и нажмите «Выбрать сертификат»: у каждого пользователя открывается свой NCALayer.

## Что внутри

| Файл | Назначение |
|---|---|
| `server/Set-NCALayerPort.ps1` | Скрипт входа: порт сессии, `NCALAYERPORT`, политика расширения, перезапуск NCALayer |
| `server/NCALayer_RDP.vbs` | Скрытый запуск скрипта из общей автозагрузки |
| `server/Remove-NCALayerAutostart.ps1` | Удаляет стандартный автозапуск NCALayer |
| `server/Set-ChromePolicyPort.ps1`, `server/Register-PolicyTask.ps1` | Запись порта в политику от SYSTEM, если у пользователей нет прав |
| `server/local/Set-NCALayerPort-Local.ps1` | Вариант B: локальное расширение без Web Store |
| `policy/*.reg` | Принудительная установка расширения и пример порта |
| `extension/` | Исходный код расширения (Manifest V3, только разрешение `storage`) |

Расширение работает только на доменах из `manifest.json`, ничего не собирает и никуда не отправляет.

## Автор

[Systemic](https://itsupports.kz) — IT-аутсорсинг для бизнеса в Алматы. Настраиваем терминальные серверы, 1С и ЭЦП под ключ. Нужна помощь с внедрением: https://itsupports.kz

## English

Run Kazakhstan's NCALayer digital-signature agent for many users on one Windows terminal server. A logon script gives every RDP session its own port via the `NCALAYERPORT` variable; a Chrome extension rewrites WebSocket connections from `127.0.0.1:13579` to that port on government portals. The port reaches the extension through Chrome managed policy (Web Store version) or a locally generated unpacked extension (offline version). No user data is collected.

## Лицензия

[MIT](LICENSE)
