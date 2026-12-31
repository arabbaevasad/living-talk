# Not friends, enemies: living talk

*[Русский текст ниже](#по-русски)*

This is the speech program for a Project Zomboid add-on. In the mod [Not friends, enemies](https://steamcommunity.com/sharedfiles/filedetails/?id=3865289859) you talk to people with buttons. With the add-on and this program you type whatever you like, and they answer in their own words.

A small language model runs on your own computer. Nothing you type leaves it.

## Setting it up

1. Subscribe to the mod and to [the add-on](https://steamcommunity.com/sharedfiles/filedetails/?id=3867256593) in the Steam Workshop and turn both on.
2. Download `living-talk-program.zip` from the [latest release](../../releases/latest) and unpack it anywhere.
3. Double-click `start.bat`. Windows may say that it doesn't know the publisher. That's true, the file isn't signed; the whole program is in `mind.ps1`, and you can read it first.
4. The first time it asks whether it may download the model (3.1 GB) and the program that runs it (31 MB). Both come from their official pages, and their checksums are compared.
5. When the window says **Ready**, play. Leave the window open; closing it ends the model.
6. In the game right-click somebody, choose Talk, and type in the line at the bottom.

## What it needs

- Project Zomboid Build 42 (42.22 or newer), single player
- Windows 10 or 11, 16 GB of memory, about 3.5 GB of disk space
- a graphics card with 6 GB is best: an answer takes about a second. On the processor alone, two to four seconds.

The model takes about 2 GB of video memory. If you play with Project Viewpoint or another heavy graphics mod on a card with 6 GB, use `start.bat -Cpu`.

## Options

| Option | What it does |
|---|---|
| `-Cpu` | leaves the graphics card to the game |
| `-Zomboid "D:\Zomboid"` | the game's folder, if you moved it with `-cachedir` |
| `-Data "D:\Models"` | where the model is kept; normally `%LOCALAPPDATA%\NotFriendsMind` |
| `-Model "D:\Models\other.gguf"` | another model you already have |

## How it works

The game writes your sentence into a text file in `Zomboid\mod_storage\militaryjuntamind`. The program reads it, asks the model and writes the answer back. The model only says what you mean and finds the words. What a person agrees to is decided by the mod, from their courage, their trust in you and their wounds. So you can't talk anybody into something they wouldn't do.

`meaning.gguf` is a small addition made for this mod. It is switched on while the model works out what you mean. On 86 new phrases it got 83 right, the plain model 73.

## If it does not work

- The window closes with an error: look into `%LOCALAPPDATA%\NotFriendsMind\server.log`.
- The game says the program is not running: wait for "Ready", then open the talk window again.
- To remove everything, delete this folder and `%LOCALAPPDATA%\NotFriendsMind`.

## Credits and licence

Apache License 2.0. Gemma 4 E2B by Google DeepMind (Apache 2.0), GGUF by Unsloth. llama.cpp by ggml.org (MIT). Code, texts and training were made with Claude, an AI by Anthropic.

---

## По-русски

Это программа речи для дополнения к Project Zomboid. В моде [Not friends, enemies](https://steamcommunity.com/sharedfiles/filedetails/?id=3865289859) с людьми говорят кнопками. С дополнением и этой программой пишешь что угодно, и они отвечают своими словами.

На твоём компьютере работает маленькая языковая модель. Что ты пишешь, никуда не уходит.

### Как настроить

1. Подпишись на мод и на [дополнение](https://steamcommunity.com/sharedfiles/filedetails/?id=3867256593) в Мастерской Steam и включи оба.
2. Скачай `living-talk-program.zip` из [последнего выпуска](../../releases/latest) и распакуй куда угодно.
3. Запусти `start.bat`. Windows может сказать, что издатель неизвестен. Это правда, подписи у файла нет. Вся программа лежит в `mind.ps1`, её можно сначала прочитать.
4. В первый раз она спросит, можно ли скачать модель (3,1 ГБ) и программу, которая её запускает (31 МБ). Всё берётся с официальных страниц, контрольные суммы сверяются.
5. Когда окно напишет «Готово», играй. Окно не закрывай: вместе с ним закроется и модель.
6. В игре щёлкни по человеку правой кнопкой, выбери «Поговорить» и пиши в строке внизу.

### Что нужно

- Project Zomboid, Build 42 (от 42.22), одиночная игра
- Windows 10 или 11, 16 ГБ памяти, около 3,5 ГБ на диске
- лучше видеокарта на 6 ГБ: ответ приходит примерно за секунду. На одном процессоре за две-четыре.

Модель занимает около 2 ГБ видеопамяти. Если играешь с Project Viewpoint или другим тяжёлым графическим модом на карте с 6 ГБ, запускай `start.bat -Cpu`.

### Если не работает

- Окно закрылось с ошибкой: загляни в `%LOCALAPPDATA%\NotFriendsMind\server.log`.
- Игра пишет, что программа не запущена: дождись «Готово» и открой окно разговора заново.
- Чтобы всё удалить, сотри эту папку и `%LOCALAPPDATA%\NotFriendsMind`.
