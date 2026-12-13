# Ресурсы и права · v0.2

Дата проверки — 13 декабря 2026 г. Платных ресурсов нет. Реестр охватывает исходники и экспортированную игру.

## Сторонние материалы и геометрия

Все перечисленные ниже ресурсы предоставлены по [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/). Разрешены изменение, коммерческое использование и распространение, включая распространение исходных ресурсов. Авторство указано для прослеживаемости. Лицензия на ресурс не распространяется автоматически на оформление сайта, логотипы или референсные скриншоты.

[Лицензия Poly Haven](https://polyhaven.com/license) проверена на странице библиотеки. Авторов сверяли с метаданными `api.polyhaven.com/assets`. Исходные файлы выбирались через `api.polyhaven.com/files/{id}` в варианте glTF 1K.

| Ресурс и ссылка | Автор | Файлы в проекте и использование |
| --- | --- | --- |
| [Terrazzo Tiles](https://polyhaven.com/a/terrazzo_tiles) | Amal Kumar | `art/surfaces/terrazzo_tiles_*`, цвет, нормали OpenGL и упаковка AO/roughness/metallic. Цвет нейтрализован шейдером пола, шероховатость читается из G. |
| [Oak Veneer 01](https://polyhaven.com/a/oak_veneer_01) | Jenelle van Heerden | `art/surfaces/oak_veneer_01_*`, цвет и шероховатость шпона на торцах, стене и кассе |
| [White Plaster 02](https://polyhaven.com/a/white_plaster_02) | Rob Tuytel | `art/surfaces/white_plaster_02_*`, отделка задней стены |
| [Concrete Floor 02](https://polyhaven.com/a/concrete_floor_02) | Rob Tuytel | `art/surfaces/concrete_floor_02_*`, бетон склада |
| [Asphalt 02](https://polyhaven.com/a/asphalt_02) | Rob Tuytel | `art/surfaces/asphalt_02_*`, улица |
| [Cardboard Box 01](https://polyhaven.com/a/cardboard_box_01) | Rahul Chaudhary | `art/props/cardboard_box_01*`, коробка в руках и на складе. Подогнана под исходную коллизию. |
| [Street Lamp 01](https://polyhaven.com/a/street_lamp_01) | Josh Dean | `art/props/street_lamp_01*`, наружные фонари |
| [Potted Plant 01](https://polyhaven.com/a/potted_plant_01) | Rico Cilliers | `art/props/potted_plant_01*`, растения в торговом зале |
| [MakeHuman hm08, base.obj](https://github.com/makehumancommunity/makehuman/blob/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data/3dobjs/base.obj) | Data Collection AB, Joel Palmius, Jonas Hauquier, 2020 | `art/props/portrait.obj`, фрагмент лица и шеи. Статус CC0 указан в заголовке самого OBJ с сентября 2020 года. Удалены вспомогательные группы и тело, геометрия центрирована, масштабирована и снабжена сглаженными нормалями. Код MakeHuman не используется. |

Реквизит обработан в Blender 4.3.2. Объединены части, упрощены сетки, уменьшены карты, выполнен экспорт GLB. Для коробки, фонаря и растения коэффициенты Decimate соответственно 0,115, 0,14 и 0,064. Рядом с GLB хранятся извлечённые Godot карты с тем же префиксом и лицензией. ambientCG и Quaternius рассматривались при подборе, их ресурсы в сборку не входят.

## Собственная работа

- Интерьер, освещение, конструкции оборудования, мебель, вывески, витрины, большая часть улицы, корпуса и детали товаров, волосы, одежда, артикуляция фигур, звуки, оформление и игровой код созданы для проекта.
- Иллюстрации и надписи нанесены через `tools/labels.py` → `tools/labels.svg` → `art/labels.png`. Для пересборки нужны Python 3, Inkscape и установленные DejaVu Sans и DejaVu Serif. Шрифты применялись для растеризации, файлы шрифтов в комплект не добавлялись. [Лицензия DejaVu](https://dejavu-fonts.github.io/License.html). В игре используется встроенный шрифт Godot.
- Названия на упаковках придуманы для прототипа. Проверка товарных знаков для коммерческого релиза не проводилась.
- Кадры в `screenshots/` получены из проекта Godot. Снимки из Steam служили для анализа и не включены в игру и исходники.

## Движок

[Godot Engine](https://godotengine.org/license/) распространяется по MIT. Скрипт сборки извлекает лицензию и уведомления о компонентах из установленной версии в `GODOT-LICENSES.txt`. Этот реестр относится к ресурсам и не задаёт лицензию на весь проект.
