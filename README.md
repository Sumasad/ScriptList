# Script List

Скрипт для MoonLoader на серверах Samp-Rp. Показывает, для чего нужен каждый скрипт, какие у него команды, и умеет скачивать и удалять скрипты прямо из игры. Есть поиск по названию и автору. Пожелание или ошибку можно отправить со страницы «Написать автору». Языки: русский, украинский, английский.

## Установка

1. Нужны SAMPFUNCS и MoonLoader 026 или новее.
2. Скачайте `ScriptList.lua` и положите в папку `moonloader`.
3. Зайдите в игру и введите `/open`. Недостающие библиотеки скрипт скачает сам.

## Как добавить скрипт

Положите файл в папку `scripts` и добавьте блок в `scriptlist.json`. Он появится в меню у всех.

```json
{
  "name": "MyScript", "file": "MyScript.lua", "category": "job",
  "about": { "ru": "Описание", "uk": "Опис", "en": "Description" },
  "commands": [ { "key": "/my", "ru": "меню", "uk": "меню", "en": "menu" } ]
}
```

- `name` должен совпадать с `script_name` в самом скрипте.
- `file` - только латинские буквы, цифры, `-` и `_`.
- `category` - `job` (работы), `org` (организация) или `other` (другое).

## Папка libs

Копии библиотек, без которых не работают Script List и Rubin Jobs: Moon ImGui 1.1.5 (автор FYP, https://www.blast.hk/threads/19292/), SAMP.Lua (папка `samp`, https://github.com/THE-FYP/SAMP.Lua), стандартные библиотеки MoonLoader (BlastHack Team) и шрифт Font Awesome 4.7.0 (https://fontawesome.com). Файлы нельзя менять, скрипт проверяет их хеш.
