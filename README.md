# Comparador de precios de proveedores de imprenta

Este README lo explica todo: qué es, dónde está el código, cómo arrancarlo y cómo trabajar con él. Está escrito para quien herede el proyecto y tenga que conectar APIs, añadir proveedores, cambiar la web o mover los datos. Léelo entero una vez (10 min); después usa el índice.

1. [Qué es y dónde está](#1-qué-es-y-dónde-está)
2. [Arrancarlo en 5 minutos](#2-arrancarlo-en-5-minutos)
3. [Mapa del código](#3-mapa-del-código)
4. [Los datos: tablas y flujo](#4-los-datos-tablas-y-flujo)
5. [Cómo se recogen los datos hoy](#5-cómo-se-recogen-los-datos-hoy)
6. [Conectar APIs (Print24, WooCommerce, otras)](#6-conectar-apis)
7. [Añadir un proveedor nuevo](#7-añadir-un-proveedor-nuevo)
8. [Cambiar la web](#8-cambiar-la-web)
9. [Pruebas](#9-pruebas)
10. [Reglas que no se pueden saltar](#10-reglas-que-no-se-pueden-saltar)
11. [Qué está hecho y qué falta](#11-qué-está-hecho-y-qué-falta)
12. [Problemas conocidos y documentación histórica](#12-problemas-conocidos-y-documentación-histórica)

---

## 1. Qué es y dónde está

Herramienta interna para que administración compare **lo que cuesta un trabajo de imprenta en cada proveedor** y lo que cobramos nosotros (La Imprenta de Internet). Se busca un producto, se eligen sus características (cantidad, tamaño, papel, caras…) y salen una tarjeta por proveedor, el más barato marcado y la diferencia con nuestro precio. Los usuarios no son técnicos: la pantalla es de escritorio y sin jerga.

- **Proveedores:** Print24, Truyol, Onlineprinters, Printai, TusKamisetas; Stricker está en la lista pero no publica precios sin cuenta de revendedor. **Nuestra web** (`laimprentadeinternet`) es un proveedor más marcado como `own`.
- **Stack:** Python 3.12, FastAPI + Uvicorn, SQLite, Playwright (Chromium) para leer webs con navegador, web estática en `web/` (HTML + JS + CSS, sin framework ni compilación).
- **Código:** este repositorio de Git, rama `main`. La dirección donde esté alojado depende de dónde lo hayas recibido (GitHub de la agencia o carpeta compartida).
- **Los datos NO están en Git** (carpeta `data/`, ~40 MB de SQLite más cachés): viajan por ZIP entre PC (ver [§5](#5-cómo-se-recogen-los-datos-hoy)). Sin datos la web arranca pero está vacía.

> **Dónde guardarlo para el equipo.** Si se sube a otro repositorio (p. ej. la organización de la agencia) o a una carpeta compartida, hay que llevar: el repositorio completo **sin** `.env`, `.venv`, `data/` ni `dist/`; y, aparte, el ZIP de datos (`dist/API-para-otro-pc.zip`, lo genera la opción 6 de `herramientas/Herramientas.cmd`). Los secretos nunca viajan en el repositorio ni en el ZIP (ver [§6](#6-conectar-apis)).

## 2. Arrancarlo en 5 minutos

Requisitos: Windows, Git y Python 3.12 (o 3.11+).

```powershell
git clone <dirección-del-repositorio> API
cd API
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt -r requirements-web.txt
```

Para ver datos reales, descomprime el ZIP de datos dentro de la carpeta del proyecto (debe quedar `data/catalog.sqlite3`). Después:

```powershell
.\.venv\Scripts\python.exe web_server.py --open      # http://127.0.0.1:8765
```

- `Abrir comparador.cmd` hace lo mismo con doble clic. `Abrir comparador para la oficina.cmd` lo abre a la red local (`--lan`, solo lectura para los demás PC; solo el PC anfitrión guarda precios anotados y ajustes).
- **PC nuevo desde cero, con un doble clic:** copia solo `herramientas/instalar_todo.bat` (y el ZIP de datos, si lo tienes) al PC nuevo y ejecútalo. Hace todo esto: instala Git y Python 3.12 (con `winget`), descarga el código, crea el entorno `.venv`, instala las dependencias **incluidos Playwright y Chromium**, pasa los tests, crea el `.env` desde la plantilla y descomprime los datos. La dirección del repositorio se la das como argumento (`instalar_todo.bat https://…`), en un archivo `repositorio.txt` junto al `.bat`, o te la pregunta. Reconoce `API-para-otro-pc.zip` (de la opción 6 de `Herramientas.cmd`; de él solo usa la carpeta `data`) y `API-datos.zip` (solo datos), junto al `.bat` o en Descargas.
- Si ya tienes el código y solo falta el entorno: opción 5 de `herramientas/Herramientas.cmd` (crea `.venv`, instala todo, también Playwright y Chromium, y pasa los tests).
- Después de instalar, abre el `.env` y pon las claves reales (no viajan en Git ni en el ZIP).

## 3. Mapa del código

```
web_server.py            arranca Uvicorn (puerto 8765, --lan, --open); calienta la caché del catálogo
app/api/web.py           TODOS los endpoints (FastAPI) y la protección de escritura en modo red local
app/services/            lógica de negocio (sin red):
  workbench.py             PROVIDERS, IVA, búsqueda/catálogo, presupuestos, precios de referencia, caché en memoria
  cards.py / products.py   formularios de características (tarjetas de visita / cualquier producto)
  compare.py               comparación honesta: idéntico vs parecido, tramos de cantidad, precio estimado
  request_parser.py        entiende el texto de un pedido de cliente (reglas, sin IA externa)
  manual_prices.py         precios anotados a mano (tabla aparte)
  print24_captures.py      importar capturas de DevTools de Print24 (ver §6)
  app_settings.py          ajustes de pantalla (botón «Configuración»)
app/collectors/          LECTORES: salen a Internet y escriben en SQLite (uno por proveedor, ver §5)
  offers.py                tabla común supplier_offers y su escritura atómica
  pacing.py                pausas humanas al azar entre peticiones
  status.py                «Estado de los datos»
  woocommerce.py           importación de solo lectura de la tienda propia
  tarifa_propia.py / tarifa_textil.py   cargan el Excel de tarifas propias
app/parsers/             price_matrix.py (respuesta de precios de Print24), product_page.py
web/                     index.html, app.js (buscador, paneles), tarjetas.js (pantalla guiada), ajustes.js,
                         simple.css (diseño actual; sobreescribe style.css), print24-test.* (importar capturas)
tests/                   pytest; tests/browser/ = Playwright + axe (móvil y escritorio, claro/oscuro)
herramientas/            Herramientas.cmd (menú de recogida/traslado), instalar_todo.bat, LEEME.md
docs/                    documentación de investigación y decisiones (ver §12)
```

`CLAUDE.md` de la raíz es la **memoria viva del proyecto**: una línea por decisión técnica con fecha y el porqué. Si te preguntas «¿por qué está hecho así?», búscalo ahí primero.

## 4. Los datos: tablas y flujo

**Flujo:** lector → (caché HTML/JSON en `data/cache/<proveedor>/`) → SQLite `data/catalog.sqlite3` → API (`web.py`) → web. El usuario ve los precios como **referencia**; nada automático entra en un ranking sin que la persona confirme la equivalencia.

`data/catalog.sqlite3` (lo escriben los lectores):

| Tabla | Qué guarda |
|---|---|
| `supplier_offers` | **Modelo común** de precios de todos los proveedores salvo la parte antigua de Print24. Una fila = un precio de una variante a una cantidad. Clave: `(provider, product_url, group_label, variant, quantity)`. Campos: `price_kind` (`unit`/`total`), `price` (texto Decimal), `tax_status` (`net`/`gross`/`unknown`), `shipping` (`included`/`excluded`/`unknown`), `scope` (texto: qué incluye el precio), `delivery_days`, `spec_json` (características legibles), `observed_at`. |
| `supplier_pages` | Qué páginas se intentaron leer y si salió `ok` o `failed` (con el motivo). Las «solo enlace» son `failed` con una nota. |
| `own_costs` | Coste de proveedor por producto y cantidad (sale del Excel de tarifas) para mostrar nuestro margen. |
| `prices`, `configurations`, `product_pages`, `product_specs`, `catalog_urls`, `quantities`… | Print24 (modelo propio por su matriz de precios). |
| `shop_products`, `shop_categories` | Tienda WooCommerce propia (nombre, tipo, estado, SKU, precio base, categorías). |
| `sync_runs`, `sitemap_fetches`… | Trazas internas. |

`data/workbench.sqlite3` (lo escribe la web, **no** se pierde al recoger): presupuestos manuales, precios anotados a mano (`manual_prices`) y ajustes (`app_settings`).

Reglas del modelo: el dinero es siempre **texto/`Decimal`, nunca `float`**; si la página no dice si el precio lleva IVA o envío se guarda `unknown` y no se asume nada; los precios se muestran sin IVA y con IVA (21 %, `IVA` en `workbench.py`); lo de IVA desconocido no entra en «lo más barato».

Escritura: `offers.replace_offers` / `replace_group` sustituyen **atómicamente** lo de una ficha o un grupo de direcciones; si un lector falla a medias, lo anterior se conserva. SQLite va en modo WAL con espera larga, así que varios lectores pueden escribir a la vez.

## 5. Cómo se recogen los datos hoy

Cada proveedor tiene su lector en `app/collectors/`. Se lanzan con `python -m app.collectors.<nombre> [URL…]` o, todo junto, con el menú `herramientas/Herramientas.cmd`.

| Proveedor | Lector | Cómo lee | Notas |
|---|---|---|---|
| Print24 | `sitemaps` → `products` → `specs`; `print24_options`, `print24_quantities` | HTML de la ficha (JSON del configurador) y, con navegador, la respuesta `price-matrix` que recibe la propia página | La ruta de precios directa devuelve vacío fuera de un navegador: **no se evade** (ver §6) |
| Truyol | `truyol` | Chromium; elige opciones y lee la tabla `#tabla-precios` | `--grupo tarjetas|flyers|todos|catalogo` |
| Onlineprinters | `onlineprinters` | HTML con caché (sitemap) | Su ruta `tpl_productConfigurationJson` está prohibida por robots.txt |
| Printai | `printai` | HTML con caché | `price_calculate.php` prohibida: un solo precio por ficha; el resto se anota a mano |
| TusKamisetas | `tuskamisetas` | HTML: «PRECIO POR CANTIDADES» | IVA desconocido |
| Nuestra web | `laimprentadeinternet` | Chromium sobre los configuradores Uni CPO (22 páginas) | Precio real calculado por la propia web (`admin-ajax.php`, permitido por robots.txt) |
| Nuestra tienda | `woocommerce` | API REST de solo lectura | Ver §6 |
| Tarifas propias | `tarifa_propia`, `tarifa_textil` | Excel «precios la imprenta de internet 2024.xlsx» | El Excel y sus cifras no van a Git |

**Dos PC.** Las recogidas largas (muchas horas con pausas) se hacen en **un PC dedicado** («el otro PC»); el PC de desarrollo no recoge. Los datos viajan: opción 6 «Empaquetar» de `Herramientas.cmd` → `dist/API-para-otro-pc.zip` → se descomprime en el PC de desarrollo. **Antes de empaquetar hay que parar la recogida (opción 4)**: un ZIP hecho a mitad trae datos incompletos y sobrescribirlo sobre una base más completa pierde precios. Revisa siempre el ZIP contra la base actual antes de importarlo.

## 6. Conectar APIs

### 6.0 Varias APIs a la vez: el método común

Se espera conectar **varias** APIs de proveedores (no solo una o dos), así que el método es el mismo para todas: **un módulo por API, una clave por proveedor en el `.env`, y todo escribe en la misma tabla `supplier_offers`**. Así la web no cambia: en cuanto un proveedor tiene precios en esa tabla, sale solo en las búsquedas.

Estado de cada proveedor (actualízalo al conectar cada API):

| Proveedor | Cómo se obtienen hoy los precios | API |
|---|---|---|
| Print24 | Lectura de fichas + capturas manuales | Clave oficial pendiente de recibir (§6.1) |
| Nuestra tienda (WooCommerce) | `woocommerce.py`: catálogo y estado | **Hecha**, solo lectura (§6.2) |
| Nuestra web (configuradores Uni CPO) | Chromium sobre cada configurador | Sin API; ver §6.4 |
| Truyol | Chromium sobre su tabla de precios | Por preguntar al proveedor |
| Onlineprinters | HTML con caché | Por preguntar al proveedor |
| Printai | HTML con caché | Por preguntar al proveedor |
| TusKamisetas | HTML con caché | Por preguntar al proveedor |
| Stricker | No publica precios sin cuenta de revendedor | Por preguntar al proveedor |

«Por preguntar» significa que no se sabe todavía si ofrecen API: **no lo supongas**, se pregunta al proveedor y se pide su documentación.

**Receta para cada API nueva** (repítela por proveedor):

1. **Pide y lee la documentación** del proveedor: dirección base, autenticación, límites de uso, qué devuelve y con qué IVA/envío. No inventes campos.
2. **Clave en el `.env`** con el prefijo del proveedor: `<PROVEEDOR>_API_URL`, `<PROVEEDOR>_API_KEY` (y `<PROVEEDOR>_API_SECRET` si hace falta), por ejemplo `PRINT24_API_KEY`, `TRUYOL_API_KEY`. Añade las mismas variables a `.env.example` con valores de ejemplo (§6.3). Una clave por proveedor y, si se puede, de **solo lectura**.
3. **Un módulo por API** en `app/collectors/<proveedor>_api.py`, con la forma de `woocommerce.py`: leer credenciales del `.env`, solo `GET` de las rutas necesarias (lista cerrada `ALLOWED`), solo HTTPS, sin redirecciones, clave en la cabecera (nunca en la URL), errores que no muestran la clave y `pacing.human_pause()` entre peticiones.
4. **Escribe en `supplier_offers`** con `offers.replace_offers(db, provider, url, name, rows, observed_at)` (§4). Rellena `tax_status` y `shipping` con lo que diga la API; si no lo dice, `unknown`.
5. **Pruebas** con respuestas inventadas (copia el estilo de `tests/test_woocommerce.py`): comprueba que rechaza rutas no permitidas, que no filtra la clave y que sustituye sin duplicar.
6. **Regístralo** en `app/collectors/status.py` (sale en «Estado de los datos») y en el menú `herramientas/Herramientas.cmd` (opción 1), y actualiza la tabla de arriba y `CLAUDE.md`.
7. **Convive con la lectura de web**: mientras la API no cubra un producto, el lector de web sigue sirviendo. `replace_group` solo sustituye lo del grupo que escribes, así que no pisas otros proveedores ni otros productos.

**Si el código de varias APIs se repite** (leer el `.env`, pedir con límite de ritmo, enmascarar claves), extráelo a un único módulo común (por ejemplo `app/collectors/api_client.py`) en vez de copiar `woocommerce.py` cinco veces. Hazlo cuando tengas la segunda API real, no antes: así sabrás qué es realmente común.

### 6.1 Print24 — clave oficial pendiente

Print24 va a dar una **clave de API oficial** (tarda unas dos semanas desde la petición) y habrá que pedir también su documentación. Hasta entonces los precios de Print24 salen de leer sus fichas y de capturas manuales. **No** hay todavía ningún código que use la clave. Cuando llegue:

1. Lee su documentación (rutas, autenticación, formato) antes de escribir nada; no supongas campos.
2. Guarda la clave en el `.env` del PC que recoge (ver 6.3), nunca en Git ni en un chat.
3. Crea `app/collectors/print24_api.py` siguiendo el patrón de `woocommerce.py` (§6.2): solo lectura, HTTPS, sin redirecciones, clave en cabecera, errores sin claves, pausas con `pacing`.
4. Escribe los precios con `offers.replace_offers` en la tabla común `supplier_offers` (proveedor `print24`), con `tax_status`/`shipping` según lo que diga la API.
5. Añade pruebas con **datos inventados** (ver `tests/test_woocommerce.py` como ejemplo).

Hay un borrador del correo a Print24 y notas de la investigación en `docs/borrador_correo_print24.md` y `docs/investigacion_api.md`.

**Importante — acceso no autorizado.** Print24 protege su ruta de precios con un token de sesión que añade su propia web. Se decidió **no** reutilizar cookies, la cabecera `Auth` ni tokens copiados de un navegador para llamar a esa ruta desde Python: es saltarse su comprobación anti-bots. La clave oficial es la vía correcta.

**Importación manual de capturas (sirve mientras tanto).** Página `http://127.0.0.1:8765/print24-test`: se pega solo el JSON de las pestañas **Response** (y opcionalmente **Payload**) de la petición `price-matrix` de DevTools, y se escribe a mano la configuración. El texto se rechaza si parece llevar cookies, `Authorization`, `Bearer` o tokens. Código: `app/services/print24_captures.py` (+ `parse_matrix` en `app/parsers/price_matrix.py`). **No** es una integración en vivo.

### 6.2 WooCommerce (nuestra tienda) — hecho, solo lectura

`app/collectors/woocommerce.py`. Hace `GET` de `products` y `products/categories` de `/wp-json/wc/v3/` con una clave de **solo lectura**. Por diseño nunca pide pedidos ni clientes (`ALLOWED` lo impide, con prueba), rechaza redirecciones y direcciones no HTTPS, y manda la clave por autenticación básica en la cabecera (no en la URL).

```powershell
.\.venv\Scripts\python.exe -m app.collectors.woocommerce
```

Sirve para saber qué productos publicados de la tienda tienen precios en el comparador (`GET /api/shop/coverage`). **Los precios de los configuradores NO vienen de WooCommerce** (se calculan al elegir opciones); esos los lee `laimprentadeinternet.py`. Pendiente: valorar si los productos variables (sellos, lonas, vinilos) pueden leerse con `products/<id>/variations`.

### 6.3 Dónde van las claves (`.env`)

Cada PC tiene su propio `.env` en la raíz del proyecto (Git lo ignora). La plantilla `.env.example` sí va a Git y **solo con valores de ejemplo**:

```
PRINT24_DATABASE=data/catalog.sqlite3
WOO_URL=https://laimprentadeinternet.com
WOO_KEY=ck_pega_aqui_la_clave_de_cliente
WOO_SECRET=cs_pega_aqui_el_secreto_de_cliente
```

La clave de WooCommerce se crea en *WooCommerce → Ajustes → Avanzado → API REST → Añadir clave → Permisos: Solo lectura*. Para cada API nueva: añade sus variables a `.env.example` (con ejemplos), con el prefijo del proveedor (`PRINT24_API_KEY`, `TRUYOL_API_KEY`…, ver §6.0), y léelas con el mismo `load_env`/`credentials` de `woocommerce.py`. Cada PC rellena su propio `.env`; las claves no se comparten por Git ni por el ZIP. No pegues claves reales en `CLAUDE.md`, en `docs/`, en el chat ni en el ZIP de datos.

### 6.4 Uni CPO (configurador de nuestra web)

Hoy se leen los precios abriendo cada configurador en Chromium (≈600 combinaciones, unas 7 h con pausas humanas). Si algún día se puede exportar la configuración de Uni CPO desde el panel de WordPress (*Ajustes de Uni CPO*), se podría calcular sin navegador; no hay exportación en el proyecto (`data/uni-cpo/` está previsto pero vacío).

## 7. Añadir un proveedor nuevo

1. **Revisa `robots.txt` y los términos** del proveedor. No llames a rutas que prohíba; no evadas bloqueos, captchas ni anti-bots.
2. Añádelo a `PROVIDERS` en `app/services/workbench.py` (`id`, `name`, `url`, `initials`, `specialty`).
3. Crea `app/collectors/<id>.py` con la forma de los demás: descarga con pausa y caché (`fetch_cached` en `sitemaps.py`) o con Playwright (`truyol.py` es el ejemplo más completo), extrae `rows` (`quantity`, `kind`, `price`, `currency`, `tax`, `shipping`, `scope`, `delivery_days`) y guarda con `offers.replace_offers(db, provider, url, name, rows, observed_at)`. Usa `pacing.human_pause()` entre peticiones y `pacing.add_arguments/apply` en la línea de órdenes.
4. Añade un **canario**: la primera petición real debe devolver datos o se para todo (ver `check_canary` en `print24_quantities.py`).
5. Registra el proveedor en `app/collectors/status.py` (para que salga en «Estado de los datos») y, si procede, en la opción 1 de `herramientas/Herramientas.cmd`.
6. Prueba con HTML/JSON **inventado o recortado** en `tests/fixtures/` (nunca con cifras reales).

## 8. Cambiar la web

- `web/index.html` carga `simple.css` (diseño oscuro actual) después de `style.css`, y los scripts `app.js`, `tarjetas.js` y `ajustes.js`. Hay una **CSP estricta** (`style-src 'self'`): **no se pueden usar estilos en línea** (`style="…"`); todo va en archivos `.css`.
- Los scripts llevan una versión en la URL (`app.js?v=106`). Al cambiar un `.js` o `.css`, sube ese número en `index.html` o el navegador seguirá con la copia vieja (síntoma típico: «cardsTool is not defined»; arreglo temporal: Ctrl+F5).
- `web/tarjetas.js` es la pantalla guiada (buscador → características → tarjetas por proveedor); `app.js` tiene el buscador, el pedido del cliente, «Precios anotados» y «Estado de los datos».
- Los endpoints están todos en `app/api/web.py`. En modo red local (`--lan`) las rutas que escriben solo las acepta el PC anfitrión (lista de prefijos protegidos cerca de la definición de la aplicación).
- Antes de tocar la maquetación mira las decisiones de pantalla en `CLAUDE.md` (adaptable a cualquier ventana, accesibilidad, colores con contraste AA).

## 9. Pruebas

```powershell
.\.venv\Scripts\python.exe -X utf8 -I -m pytest -q
```

Unas 318 pruebas, todas con datos **inventados**. `tests/browser/` abre la web real en Chromium (móvil 375 px y escritorio 1440 px, claro y oscuro; sin errores de consola, sin scroll horizontal, contraste WCAG AA con axe-core); se saltan solas si falta Chromium o `requirements-test.txt`. `tests/test_*_real.py` solo comprueban invariantes sobre datos reales locales y se saltan si no existen. No metas cifras reales ni datos de clientes en los tests ni en Git.

## 10. Reglas que no se pueden saltar

Vienen del responsable del proyecto (autorización de scraping de octubre de 2026):

- Comprobar `robots.txt` antes de leer; no llamar a rutas que prohíba.
- Pausa **al azar** entre peticiones (30–60 s por defecto, nunca menos de 5 s; `app/collectors/pacing.py`).
- Sin cookies, sin login, sin redirecciones (se usa la URL canónica), caché de 30 días.
- Un bloqueo, un captcha o un error HTTP **detiene** la recogida; una ficha ilegible se anota y se salta.
- No desactivar la verificación TLS.
- No usar sesiones, cookies ni tokens copiados de un navegador para llamar a APIs de un proveedor.
- No ampliar de unas pocas fichas de prueba a todo el catálogo de un proveedor sin enseñar los resultados y tener la confirmación del responsable del proyecto.
- Las recogidas largas se hacen en el PC de recogida, no en el de desarrollo.
- Ningún secreto en Git. Los CLAUDE.md y los `docs/` no llevan claves.

## 11. Qué está hecho y qué falta

**Hecho:** comparador completo (búsqueda, tarjetas por proveedor, diferencia con nuestro precio y margen), lectores de Print24, Truyol, Onlineprinters, Printai, TusKamisetas y nuestra web (22 configuradores), importación del Excel de tarifas (tarjetas y resto, textil y tazas), importación de WooCommerce, precios anotados a mano, importación manual de capturas de Print24, estado de los datos, empaquetado y traslado entre PC.

**Pendiente (por orden de utilidad):**
1. **API oficial de Print24** cuando llegue la clave y su documentación (§6.1).
2. **Recogida completa en el PC de recogida:** Truyol entero (`--grupo catalogo`), Print24 cantidades/opciones de todo el catálogo, el resto de configuradores de nuestra web (los que no tienen selector de cantidades —lonas, roll-ups, vinilos, sellos, banderas…— siguen como enlace).
3. Confirmar contra WooCommerce los precios de camisetas, sudaderas y tazas (hoy salen solo del Excel).
4. Hojas del Excel sin cargar (packaging, pósters, pegatinas en bobina, flyers y dípticos del Excel): costes desfasados o columnas ambiguas.
5. Mejoras discutidas, sin hacer: recogida semanal automática, copia de seguridad de `workbench.sqlite3`, historial de precios, tests de Playwright antes de cada despliegue.

## 12. Problemas conocidos y documentación histórica

- **Windows con «Control de aplicaciones»** (Smart App Control/WDAC) puede bloquear `.exe` nuevos (p. ej. `pip.exe` en un entorno nuevo). Python sí funciona: usa `python -m pip …`.
- **Bash en Windows:** los `.sh` se ejecutan con Git Bash; WSL no funciona en el PC de desarrollo.
- **Print24 devuelve vacío** a clientes que no son un navegador y la ficha sin clic de cantidad solo trae algunas cantidades.
- **El ZIP a medias** pierde datos (ver §5): para y reempaqueta.
- Documentación histórica en `docs/` (nada de esto hace falta para trabajar; si contradice a este README o a `CLAUDE.md`, mandan estos): `cuaderno-prototipo-print24.md` (notas del primer prototipo de Print24, con los comandos antiguos de descubrimiento, sitemaps y fichas), `proveedores.md` (inventario), `arquitectura.md` y `investigacion_api.md` (diseño inicial; parte está superada), `print24_configurador.md`, `producto_flyers.md`, `validacion.md` y `MIGRACION.md`. 
