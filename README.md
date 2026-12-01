# Пепел и Чары II: Королевства

Пиксельная RPG-песочница для Android и Windows x64 на Godot 4.3. Создайте героя, доберитесь до поселения и откройте «Сумка → Герой → Пограничный совет». Там можно снарядить ополчение или отправить посла. Победа или перемирие открывают Пепельную переправу. После Регента откроется Стеклянное море.

[Скачать APK 1.0.2 для Android](https://github.com/cTaPblu25rus/Pepel-Kingdoms2/releases/download/v1.0.2/PepelKingdoms2-1.0.2.apk) · [Скачать игру для Windows x64](https://github.com/cTaPblu25rus/Pepel-Kingdoms2/releases/download/v1.0.2/PepelKingdoms2-Windows.zip) · [SHA-256](https://github.com/cTaPblu25rus/Pepel-Kingdoms2/releases/download/v1.0.2/SHA256SUMS.txt)

При запуске появляется зимняя Пепельная переправа. Версия 1.0.2 устанавливается поверх 1.0.1 и продолжает её сохранение. Новый пролог начинается при создании нового мира. Android-пакет использует идентификатор `com.pepel.kingdoms2.game`. Он устанавливается отдельно от тестовых сборок, их сохранения остаются в прежнем приложении. На Windows распакуйте весь ZIP в одну папку и запустите `PepelKingdoms2.exe`.

## Совместная игра и моды

В меню «Играть вместе» можно создать мир или подключиться к хозяину. Для соединения через интернет нужен доступный адрес сервера. [Инструкция по сетевой игре](docs/MULTIPLAYER.md).

Моды рецептов подключаются через «Настройки → Моды рецептов».

## Исходники

Откройте `game/project.godot` в Godot 4.3 и нажмите F5. Для проверки кампании без окна выполните из корня репозитория:

```sh
godot --headless --path game --editor --import
godot --headless --path game -- --auto-frontier
```

[Автоматические сборки и проверки](https://github.com/cTaPblu25rus/Pepel-Kingdoms2/actions) · [Авторы игровых ресурсов](game/CREDITS.txt)
