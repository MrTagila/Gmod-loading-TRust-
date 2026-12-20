# Rust-style загрузочный экран для Garry's Mod

Загрузочный экран (`index.html`) с иконкой T. Хостится бесплатно через GitHub Pages.
В папке `addon/` лежит ESC-меню и Lua-загрузка (необязательно).

## Подключение за 4 шага

1. Создайте репозиторий на GitHub (публичный) и загрузите в него файлы из этой папки
   (`index.html`, `.nojekyll`, `README.md`, `addon/`).
2. В репозитории: **Settings → Pages → Build and deployment**
   - Source: **Deploy from a branch**
   - Branch: **main**, папка **/(root)** → **Save**
3. Через минуту-две страница будет доступна по адресу:
   `https://ВАШ_НИК.github.io/НАЗВАНИЕ_РЕПО/`
4. В `server.cfg` вашего сервера Garry's Mod добавьте:
   ```
   sv_loadingurl "https://ВАШ_НИК.github.io/НАЗВАНИЕ_РЕПО/"
   ```
   и перезапустите сервер (или выполните эту команду в консоли сервера).

> Ссылку вида `raw.githubusercontent.com/...` использовать нельзя: GitHub отдаёт её
> как простой текст, и страница не отрисуется. Нужен именно GitHub Pages.

## Настройка

В `index.html` в блоке `<script>`:
- `TIPS` — список советов;
- `BACKGROUNDS` — ссылки на свои фоновые картинки (можно оставить пустым).

После правки сделайте commit в `main`, Pages обновится сам (иногда нужна минута).

## ESC-меню (необязательно)

Папку `addon/` скопируйте на сервер как `garrysmod/addons/rust_esc/`
(должен получиться путь `addons/rust_esc/lua/autorun/client/cl_rust_esc.lua`).
