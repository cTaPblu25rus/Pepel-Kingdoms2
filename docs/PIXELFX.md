# Интеграция PixelFX

Upstream: https://github.com/patch-gg/pixelfx (MIT).

Текущая магическая атака — собственный временный эффект GDScript. Не является импортом PixelFX.

## Следующий шаг
Клонировать upstream, установить зависимости по его инструкции, выполнить:
```sh
node tools/render.mjs ice/frost-nova --sheet
node tools/render.mjs fire/campfire --sheet
node tools/render.mjs melee/sword-slash --sheet
node tools/render.mjs holy/heal --sheet
```
Скопировать сгенерированные PNG и JSON в assets/fx, сохранить лицензию MIT, создать SpriteFrames по прямоугольникам, длительностям и pivot из JSON. Проверить прозрачность, размеры и отсутствие встроенного манекена. Для Android использовать nearest filtering, лимит одновременных анимаций и освобождение узлов после завершения.
