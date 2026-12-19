<p align="center">
  <img src="Resources/AppIcon.png" width="132" alt="Icono de Aire">
</p>

<h1 align="center">Aire</h1>
<p align="center"><strong>Tu Mac, con espacio para respirar.</strong><br>
Monitor y optimizador de memoria para macOS con cabina de aviación de los años veinte.</p>

<p align="center">
  <img alt="macOS 13+" src="https://img.shields.io/badge/macOS-13%2B-0B1622?style=flat-square">
  <img alt="Swift 5" src="https://img.shields.io/badge/Swift-5-9E6A1E?style=flat-square">
  <img alt="Universal" src="https://img.shields.io/badge/universal-x86__64%20%2B%20arm64-7C261E?style=flat-square">
  <img alt="Freemium" src="https://img.shields.io/badge/plan%20gratuito%20%2B%20Edici%C3%B3n%20Piloto%2019%20%E2%82%AC-A57427?style=flat-square">
  <img alt="TarsisTools" src="https://img.shields.io/badge/por-TarsisTools-9E6A1E?style=flat-square">
</p>

> **Repositorio:** [github.com/tarsistools/TarsisTools](https://github.com/tarsistools/TarsisTools)  
> **Release v1.2 — Edición Piloto:** [Descargar](https://github.com/tarsistools/TarsisTools/releases/tag/v1.2) · [DMG](https://github.com/tarsistools/TarsisTools/releases/download/v1.2/Aire-1.2.dmg) · [ZIP](https://github.com/tarsistools/TarsisTools/releases/download/v1.2/Aire-1.2.zip)  
> **Web:** [tarsis-tools-web.tarsistools.workers.dev/aire](https://tarsis-tools-web.tarsistools.workers.dev/aire/) · **Soporte:** `tarsistools@gmail.com`

**Aire** es una app nativa de macOS que convierte la gestión de memoria en una cabina de aviación de los años veinte: un altímetro de latón, un registro de apps a bordo, una bitácora de vuelo y un boleto de la **Edición Piloto**. Es un producto de **TarsisTools**, 100 % local y sin telemetría.

- **Plan gratuito real:** monitor en la barra de menús, altímetro de memoria, desglose completo, cierre manual de apps y **3 liberaciones rápidas de caché al día**.
- **Edición Piloto:** **19 €, pago único** (precio de lanzamiento, impuestos incluidos según el país). Desbloquea liberaciones ilimitadas, limpieza profunda guiada, copiloto automático, avisos de apps inactivas, notificaciones, bitácora de vuelo, personalización de cabina y hasta **2 Macs** con una misma clave `AIRE-…`.
- **Siete idiomas:** inglés (principal), español, italiano, ruso, francés, alemán y chino. La App sigue el idioma del Mac por defecto (con inglés como respaldo) y permite cambiarlo al instante en **Ajustes › General**.
- **Licencia validada en Polar:** Polar Software, Inc. actúa como **Merchant of Record** y entrega las claves; la App las activa, valida y desactiva contra la API pública de licencias de Polar.

---

## Capturas de la cabina

> Capturas generadas con el código final y datos reales del equipo de pruebas mediante `./scripts/snapshots.sh`. En [`docs/capturas/`](docs/capturas) están las 32 imágenes (26 de la app en inglés principal y 6 del panel en los demás idiomas).

| Panel gratuito (Pergamino) | Panel Edición Piloto (Pergamino) | Panel Edición Piloto (Nocturno) |
|---|---|---|
| ![Panel gratuito](docs/capturas/01-panel-gratuito.png) | ![Panel piloto](docs/capturas/02-panel-piloto.png) | ![Panel piloto nocturno](docs/capturas/03-panel-piloto-noche.png) |

| Modo compacto | Aviso de app inactiva | Limpieza en curso |
|---|---|---|
| ![Modo compacto](docs/capturas/04-panel-compacto.png) | ![Aviso de inactiva](docs/capturas/06-alerta-inactiva.png) | ![Limpieza en curso](docs/capturas/08-limpieza-en-curso.png) |

| Torre de control · plan gratuito | Torre de control · Edición Piloto | Torre de control · Apps |
|---|---|---|
| ![Torre de control gratis](docs/capturas/09-torre-control-gratis.png) | ![Torre de control piloto](docs/capturas/11-torre-control-piloto.png) | ![Torre de control apps](docs/capturas/12-torre-control-apps.png) |

| Torre de control (Nocturno) | Boleto de la Edición Piloto | Ajustes · Licencia |
|---|---|---|
| ![Torre de control nocturna](docs/capturas/13-torre-control-noche.png) | ![Boleto Edición Piloto](docs/capturas/15-boleto-piloto.png) | ![Licencia](docs/capturas/23-ajustes-licencia-activa.png) |

| Español | Italiano | Русский |
|---|---|---|
| ![Panel en español](docs/capturas/27-panel-es.png) | ![Panel en italiano](docs/capturas/28-panel-it.png) | ![Panel en ruso](docs/capturas/29-panel-ru.png) |

| Français | Deutsch | 中文 |
|---|---|---|
| ![Panel en francés](docs/capturas/30-panel-fr.png) | ![Panel en alemán](docs/capturas/31-panel-de.png) | ![Panel en chino](docs/capturas/32-panel-zh.png) |

---

## Plan gratuito y Edición Piloto (freemium)

| Función | Plan gratuito | Edición Piloto · 19 € pago único |
|---|:---:|:---:|
| Monitor en la barra de menús con porcentaje y aviso de presión | ✅ | ✅ |
| Altímetro de memoria, desglose (apps, cableada, comprimida, caché, swap), swap y composición | ✅ | ✅ |
| Torre de control: Resumen y Apps, cierre manual de apps | ✅ | ✅ |
| Atajo global `⌥⌘M` e inicio al iniciar sesión | ✅ | ✅ |
| Liberaciones rápidas de caché | **3 al día** | **Ilimitadas** |
| Limpieza profunda guiada con confirmación | — | ✅ |
| Copiloto automático por umbral (con espera de 5 min entre intentos) | — | ✅ |
| Detección de apps inactivas (tiempo y consumo mínimo), lista de ignoradas y avisos en el panel | — | ✅ |
| Notificaciones del Centro de notificaciones con acciones Cerrar / Ignorar | — | ✅ |
| Bitácora de vuelo: gráfica de tendencia y estadísticas ampliadas | — | ✅ |
| Cabina a tu gusto: 4 modos de barra, emblema, umbrales, temas Pergamino/Nocturno, 4 pigmentos y modo compacto | — | ✅ |
| Activaciones | — | **Hasta 2 Macs** con la misma clave `AIRE-…` |
| Actualizaciones de la versión mayor 1.x | ✅ | ✅ |

- **Precio:** 19 € (EUR), pago único, sin suscripciones ni renovaciones automáticas. Los impuestos aplicables se calculan en el checkout de Polar según el país del comprador.
- **Cuota gratuita:** se reinicia a medianoche en la hora local del Mac. Los intentos cancelados en el diálogo de administrador no consumen cuota.
- **Reembolso:** garantía voluntaria de 14 días, además de los derechos legales de consumidores. Ver [`legal/RefundPolicy.md`](legal/RefundPolicy.md).
- **Prueba de la Edición Piloto:** la clave de revisión al 100 % para el propietario se gestiona en la documentación privada de TarsisTools; no se publica en este repositorio.

---

## Licencia y validación con Polar (MoR)

### Flujo de compra y activación

1. El comprador pulsa **Comprar licencia · 19 €** en la App o en la web de TarsisTools y completa el pago en el checkout seguro de **Polar Software, Inc.**, Merchant of Record.
2. Polar emite el recibo, calcula los impuestos y entrega una **clave `AIRE-…`** en la confirmación, por correo electrónico y en el Customer Portal.
3. En la App, **Ajustes › Licencia**, el comprador pega la clave y pulsa **Activar licencia**. La App llama a la API pública del Customer Portal de Polar:
   - `POST https://api.polar.sh/v1/customer-portal/license-keys/activate`
   - `POST https://api.polar.sh/v1/customer-portal/license-keys/validate`
   - `POST https://api.polar.sh/v1/customer-portal/license-keys/deactivate`
4. La App guarda la clave y el `activation_id` en el **Llavero de macOS** (`com.tarsistools.aire.license`), y el correo, estado y fecha de última validación en `UserDefaults`. No se incrusta ningún token de acceso de Polar en el binario.
5. **Sin conexión:** tras una validación correcta, la licencia sigue activa hasta **14 días**. Pasado ese plazo, la App pide revalidar con Internet. Al arrancar se revalida en segundo plano; si Polar revoca la licencia, la App vuelve al plan gratuito.
6. **Desactivar este Mac:** libera la activación en Polar para poder usar la misma clave en otro equipo. El límite es de **2 activaciones** por clave, configurable por el cliente desde el Customer Portal.

### Identificadores públicos de Polar

| Dato | Valor |
|---|---|
| Organización | `Tarsis Tools` · `ff1d1fc9-6f83-47bb-a8c6-1d4959c392ae` |
| Producto | `Aire — Edición Piloto` · `bde38c16-6ba7-4b50-9bda-1ea44e17ad22` |
| Precio | `1900` EUR fijo, pago único (`one_time`) · price id `2446e6e8-95f4-4617-bba5-d90faec62e8f` |
| Beneficio License Keys | `78f87569-7e78-4fc3-9f49-be4153ae227f` · prefijo `AIRE`, 2 activaciones, sin caducidad, desactivación por el cliente |
| Checkout Link | id `eae8bcf8-b66b-4bed-a5ec-59c71152a92f` |
| Gracia offline | 14 días |
| Límite de activaciones | 2 Macs |

La App declara estos identificadores en `Sources/AireCore/License.swift` (`AppConfig`). La web tiene el Checkout Link activo en `config.js` → `products.aire.checkout.url` (estado efectivo `paid`): ofrece la descarga gratuita de `Aire-1.2.zip` y la compra de la Edición Piloto mediante Polar.

---

## Instalación y uso

### Desde la release

- **DMG:** descarga `Aire-1.2.dmg`, ábrelo y arrastra `Aire.app` a **Aplicaciones**.
- **ZIP:** descarga `Aire-1.2.zip`, descomprímelo y arrastra la app a **Aplicaciones**.
- **Verificación:** cada archivo tiene su `.sha256` en la release. En Terminal: `shasum -a 256 -c Aire-1.2.zip.sha256`.

> **Firma ad-hoc:** la build se firma en modo ad-hoc y no está notarizada por Apple. La primera vez, macOS puede pedir confirmación: ábrela con **clic derecho › Abrir** o desde **Ajustes del Sistema › Privacidad y seguridad › Abrir igualmente**. Para distribuir sin ese aviso hace falta Developer ID + notarización.

### Guía rápida

- **Clic izquierdo** en el icono de viento: abre o cierra el panel. **Clic derecho:** menú con estadísticas, abrir la torre de control, liberar memoria, limpieza profunda, ajustes y salir.
- **⌥⌘M:** abre o cierra el panel desde cualquier app. **⌘,:** abre Ajustes cuando el panel está abierto.
- **Liberar memoria:** vacía las cachés con `purge` previa autorización de administrador y muestra el progreso y la caché liberada. En el plan gratuito quedan 3 usos al día; al agotarlos se abre el boleto de la Edición Piloto.
- **Profunda (PRO):** revisa las apps inactivas de usuario que consumen al menos 150 MB, muestra la lista y solo las cierra si confirmas; después vacía las cachés. Nunca cierra apps del sistema ni ignoradas.
- **Apps con más memoria / Torre de control › Apps:** huella física real agrupando procesos ayudantes; cierre ordenado, cierre forzado con confirmación, ignorar avisos y búsqueda/filtros/orden.
- **Avisos de apps inactivas (PRO):** se activan al estrenar la licencia; configúralos en **Ajustes › Alertas** (tiempo, consumo mínimo, ignoradas, notificaciones).
- **Bitácora de vuelo (PRO):** gráfica de tendencia en la torre de control; en el plan gratuito aparece como boleto bloqueado.
- **Cabina a tu gusto (PRO):** temas Sistema/Pergamino/Nocturno, pigmentos Latón/Carmesí/Pátina/Cielo, barra de menús, umbrales y modo compacto.

### Ajustes › Licencia

- **Plan gratuito:** muestra el precio de lanzamiento, el botón **Comprar licencia · 19 €** (abre la web de TarsisTools con el checkout de Polar), la descripción de la Edición Piloto y el formulario para pegar una clave `AIRE-…`.
- **Licencia activa:** titular, activación de este Mac, última validación, días de gracia sin conexión restantes, equipos incluidos (2 Macs), **Revalidar ahora** y **Desactivar este Mac**.
- Si la gracia offline caduca, la sección muestra un aviso y el botón **Revalidar ahora** sin tener que volver a escribir la clave.

---

## Cómo limpia la memoria (y qué no hace)

- **Cerrar una app** libera memoria real. Aire pide a la app que termine de forma ordenada (`NSRunningApplication.terminate()`); solo usa `forceTerminate()` si lo confirmas expresamente.
- **Vaciar la caché** ejecuta `/usr/sbin/purge`, la utilidad incluida en macOS, con privilegios de administrador. Vaciar la caché no aumenta necesariamente la memoria disponible para apps y puede hacer que la primera lectura de archivos sea más lenta; por eso Aire informa de la **caché liberada** y no promete milagros.
- **No modifica archivos del sistema**, no instala ayudantes permanentes, no usa `sudoers`, no inyecta código en otras apps y no manipula la compresión ni el swap.
- **Protecciones:** Finder, Dock, Centro de Control, etc. se muestran con candado y nunca se cierran automáticamente. Las apps ignoradas no generan alertas ni entran en la limpieza profunda. La limpieza profunda siempre pide confirmación.
- **Swap y compresión** son mecanismos normales de macOS: Aire los mide y los explica.

---

## Privacidad y seguridad

- **Sin telemetría, cuentas, publicidad ni rastreadores.** El código de red solo se usa para la validación de licencias y las actualizaciones automáticas.
- **Conexiones de red:** `https://api.polar.sh` cuando el usuario activa, revalida o desactiva una licencia, y GitHub (`raw.githubusercontent.com` y Releases) para comprobar e instalar actualizaciones con Sparkle. La descarga y las compras se gestionan en GitHub y en el sitio web/Polar.
- **Sin permisos de Accesibilidad.** El atajo global usa Carbon. Las notificaciones se piden de forma perezosa cuando hacen falta y el aviso dentro del panel funciona aunque se denieguen.
- **Autorización de administrador:** la contraseña se escribe en el diálogo de macOS; la App nunca la ve ni la guarda. Se usa Authorization Services de Apple y `/usr/sbin/purge`; `AuthorizationExecuteWithPrivileges` se invoca mediante `dlsym` por estar marcada como no disponible en Swift, con `osascript` como alternativa.
- **Datos localizados:** preferencias en `UserDefaults` (`com.tarsistools.aire`); clave y activación en el Llavero (`com.tarsistools.aire.license`).
- **No está en sandbox:** leer la huella de otras apps del usuario y ejecutar `purge` con autorización no cabe en el sandbox de la Mac App Store; está pensada para distribución directa.

Más detalle en [`legal/PrivacyPolicy.md`](legal/PrivacyPolicy.md) y [`legal/ThirdPartyNotices.md`](legal/ThirdPartyNotices.md).

---

## Estado de publicación, entorno y Polar

Comprobación realizada antes de publicar (sin imprimir secretos):

| Elemento | Estado |
|---|---|
| Variables exportadas en la shell | No había `GITHUB_TOKEN` ni `POLAR_*` exportadas en el entorno de la sesión. |
| Credenciales locales de TarsisTools | `~/.config/tarsis-tools/secrets.env` contiene `GITHUB_TOKEN`, `GITHUB_OWNER`, `GITHUB_REPO`, `POLAR_ACCESS_TOKEN`, `POLAR_ORGANIZATION_ID`, `CLOUDFLARE_ACCOUNT_ID`, `CLOUDFLARE_API_TOKEN` y `POLAR_SANDBOX_*` (vacías). Se leen por clave, nunca se copian al repositorio. |
| GitHub | Token válido (`GET /user` → `tarsistools`). Repositorio `tarsistools/TarsisTools` publicado con rama `main`, etiqueta `v1.1` y release con DMG, ZIP y SHA-256 (la release histórica `v1.0` se conserva). |
| Polar | Token válido. Organización `Tarsis Tools` (`ff1d1fc9-…`) **aprobada y activa** (`status: active`, payout conectado por Stripe Connect Express). Producto renombrado a `Aire — Edición Piloto` (19 €, pago único), beneficio de claves `AIRE` (2 activaciones) y Checkout Link activos y verificados por API. |
| Checkout de Polar | El Checkout Link abre la página de pago de Polar con `Aire — Edición Piloto` y el beneficio `Aire — Edición Piloto license key`; los pagos están disponibles. La compra real de prueba con el código de revisión 100 % aún está pendiente de ejecutar. |
| Sitio web | `tarsis-tools-web.tarsistools.workers.dev`: **Aire v1.2** en el catálogo y landings EN/ES. La web ofrece la **descarga gratuita** de `Aire-1.1.zip` y la compra de la **Edición Piloto** con el checkout de Polar activo (`paid`). |
| Cloudflare | El token de API guardado en `secrets.env` devuelve `Invalid API Token`; el despliegue del sitio sigue funcionando por Git (Cloudflare Workers Builds + Static Assets) al hacer push a `main`. |
| Código de revisión | Existe un descuento del 100 % para pruebas del propietario (25 usos) en Polar; su código se guarda solo en la documentación privada del sitio web, no en este repositorio público. |

> **Estado de cobro:** la organización de Polar ya está aprobada y el Checkout Link (`https://buy.polar.sh/polar_cl_RHzwPDT7k1zEPTKGUMMhQeltez2sDfILl49e72D51vP`) está activo en `config.js` → `products.aire.checkout.url`. La App está lista para activar claves reales; queda como tarea del propietario canjear el código de descuento de revisión del 100 % (privado) y completar un pedido de prueba para verificar recibo, clave `AIRE-…` y activación en Aire → Ajustes → Licencia.

---

## Arquitectura del proyecto

```text
.
├── Sources/
│   ├── AireCore/                    # Núcleo testeable sin AppKit
│   │   ├── Models.swift             # MemorySnapshot, presión e invariantes
│   │   ├── MemorySampler.swift      # host_statistics64 + sysctl (swap y presión)
│   │   ├── ProcessFootprints.swift  # proc_pid_rusage + agrupación por proceso responsable
│   │   ├── Formatters.swift         # Formato localizado (GB, %, duraciones, deltas)
│   │   ├── Localization.swift       # AppLanguage, L10n y helpers L() (7 idiomas)
│   │   ├── LocalizationCatalog.swift# Catálogo generado (492 claves × 6 idiomas + inglés)
│   │   ├── MemoryAdvisor.swift      # Recomendaciones accionables
│   │   ├── InactivityDetector.swift # Detección de inactividad pura
│   │   ├── CleanupPolicy.swift      # Umbrales, auto-limpieza y selección profunda
│   │   ├── MenuBarPresentation.swift# Texto y severidad de la barra de menús
│   │   └── License.swift            # AppConfig, FreeTierPolicy, DailyCounter, LicenseManager (Polar + Llavero)
│   └── Aire/                        # App AppKit + SwiftUI
│       ├── AppMain.swift            # Entrada, AppDelegate, menú, ventanas y paywall
│       ├── AppModel.swift           # Estado, temporizadores, cuota gratuita, licencia, gating, avisos
│       ├── Preferences.swift        # Ajustes persistidos y defaults de plan
│       ├── Theme.swift              # Paleta pergamino/noche, Futura/Copperplate/Baskerville/Avenir, altímetro, botones, switch, fondo de cartel
│       ├── StatusBarController.swift# NSStatusItem, popover, menú contextual
│       ├── WindowControllers.swift  # Ajustes, Torre de control y ventana del boleto (paywall)
│       ├── PurgeService.swift       # purge con Authorization Services + fallback
│       ├── RunningAppsProvider.swift# Apps regulares, huella y protección
│       ├── NotificationService.swift# Notificaciones locales con acciones
│       ├── LoginItemManager.swift   # SMAppService
│       ├── HotKeyManager.swift      # Atajo global ⌥⌘M (Carbon)
│       ├── MemoryComponents.swift   # Altímetro, barra, leyenda, avisos, fila, gráfica
│       ├── PopoverView.swift        # Panel detallado (gratis/Piloto) y compacto
│       ├── DashboardView.swift      # Torre de control: Resumen, Apps y bitácora bloqueada
│       ├── SettingsView.swift       # Ajustes en 7 secciones, incluida Licencia
│       └── PaywallView.swift        # Boleto de la Edición Piloto
├── Tests/AireCoreTests/TestRunner.swift # 170 comprobaciones sin dependencias
├── Tools/SnapshotMain.swift         # Generador de capturas (no se incluye en la app)
├── Locales/                         # translations.txt (fuente de traducciones) y scripts de extracción
├── scripts/                         # common.sh, build_locales.py, make_icon.*, package_dmg.sh, snapshots.sh
├── Resources/                       # Info.plist, AppIcon.icns, AppIcon.png
├── legal/                           # EULA, TermsOfSale, RefundPolicy, PrivacyPolicy, ThirdPartyNotices
├── docs/capturas/                   # 32 capturas de la interfaz final (26 de la app + 6 de idiomas)
├── build.sh / test.sh / Makefile
└── README.md
```

### Decisiones técnicas

- **Compilación sin Xcode completo:** `build.sh` usa `swiftc` y `lipo` (Command Line Tools), compila `AireCore` como biblioteca estática, genera un binario universal `x86_64` + `arm64` y lo empaqueta con `codesign` ad-hoc. Sin dependencias externas.
- **Tema de aviación de los años veinte:** paleta pergamino/noche con latón, granate y pátina; titulares en Futura (1927), rótulos grabados en Copperplate, textos editoriales en Baskerville y cuerpo en Avenir Next; altímetro con bisel de latón y escala graduada; tarjetas con doble filete; fondo de cartel con rayos de sol, rosa de los vientos y horizonte; emblema alado propio; icono vectorial generado por `scripts/make_icon.swift`.
- **Gating centralizado:** `AppModel.requirePro(_:)` abre el boleto con el motivo adecuado; las funciones Pro se bloquean también en el modelo (auto-limpieza, alertas, notificaciones, limpieza profunda, cuota gratuita, bitácora), no solo en la interfaz.
- **Cuota diaria probada:** `DailyCounter` y `FreeTierPolicy` viven en `AireCore` con pruebas de reinicio diario, límite y casos Pro.
- **Licencia:** `LicenseManager` está en `AireCore`; usa la API pública del Customer Portal de Polar (sin secreto de organización), Llavero de macOS, gracia offline de 14 días y errores localizados en los siete idiomas.
- **Localización:** inglés como idioma fuente; catálogos para español, italiano, ruso, francés, alemán y chino generados con `scripts/build_locales.py` a partir de `Locales/translations.txt`. Los textos se resuelven con `L("…")` / `L("…", args)` y los formatos numéricos usan el `Locale` del idioma activo; el cambio de idioma refresca la interfaz, el menú, la barra de menús y las notificaciones sin reiniciar.
- **Temporizadores con tolerancia:** `Timer.publish` con 20 % de tolerancia; con el panel abierto se actualiza cada 1,5 s y con todo cerrado según el ajuste (2/3/5/10 s). Solo se escanean apps si hay panel abierto o avisos Pro activos.
- **Procesos sin subprocesos:** `NSWorkspace` + `proc_pid_rusage(RUSAGE_INFO_V4)` + `responsibility_get_pid_responsible_for_pid` (con alternativa segura), la misma métrica de «Memoria» de Actividad Monitor.

---

## Compilación, pruebas y desarrollo

**Requisitos:** macOS 13 o posterior y Command Line Tools (`xcode-select --install`). No hace falta Xcode completo.

```bash
./test.sh                          # pruebas del núcleo (170 comprobaciones)
./build.sh                         # pruebas + app universal + DMG + ZIP
./build.sh --no-dmg                # solo app universal
./build.sh --skip-tests            # omitir pruebas
AIRE_ARCHS="x86_64" ./build.sh     # una sola arquitectura
./scripts/snapshots.sh /private/tmp/aire-snapshots   # capturas de interfaz
AIRE_DEBUG=1 "./dist/Aire.app/Contents/MacOS/Aire"  # diagnóstico en stdout
```

**Artefactos de `./build.sh`**

- `dist/Aire.app` — app universal firmada en ad-hoc, `LSUIElement`, icono e `Info.plist` (`com.tarsistools.aire`, versión 1.2, build 3).
- `dist/Aire-1.2.dmg` — imagen de disco comprimida con la app, acceso a `Aplicaciones` y nota de instalación.
- `dist/Aire-1.2.zip` — app comprimida para descarga directa.
- `dist/Aire-1.2.dmg.sha256` y `dist/Aire-1.2.zip.sha256` — huellas SHA-256.

**Nota sobre Command Line Tools:** si conviven `usr/include/swift/module.modulemap` y `bridging.modulemap`, `swiftc` falla con `redefinition of module 'SwiftBridging'`. `scripts/common.sh` detecta el caso y crea un `resource-dir` aislado con enlaces simbólicos en el directorio temporal, sin tocar el sistema; además usa el wrapper `/usr/bin/swiftc`.

---

## Verificación realizada

- **Pruebas automatizadas del núcleo:** **170/170** comprobaciones superadas (`./test.sh`), incluidas invariantes de `MemorySnapshot`, formato localizado (español, inglés y ruso), catálogos completos de los siete idiomas, lectura real de memoria, huella física, presión, auto-limpieza, barra de menús, recomendaciones, inactividad, selección profunda, cuota diaria gratuita, constantes de marca y precio, identificadores de Polar, errores de licencia y gracia offline de 14 días.
- **Rendimiento medido en el equipo de prueba** (Intel i5, macOS 14.8.9): 200 lecturas de memoria en ~4 ms (~0,02 ms/lectura) y escaneo de cientos de grupos de procesos en ~5 ms.
- **Pruebas funcionales de la app empaquetada (plan gratuito):**
  - Apertura/cierre del popover con clic izquierdo; tamaño de contenido 396×676 (ventana 422×702 con márgenes) y marco correcto.
  - Estado gratuito: fila de apps sin detección de inactividad, botón **Profunda** con candado, footer «Gratis · 2/3 hoy» y botón **Hazte piloto · 19 €** completo; el botón **Profunda** abre el boleto de la Edición Piloto con el motivo `deepCleanup` y cierra el popover.
  - Cuota agotada (3/3): pulsar **Liberar memoria** no lanza el diálogo de administrador; registra `quickRefresh bloqueado por cuota gratuita`, abre el boleto con motivo `quickLimitReached` y no consume más cuota.
  - Cierre del boleto con `Esc`; la app sigue viva y responde.
  - Cliente de licencias contra Polar: una clave inexistente (`AIRE-INVALID-TEST-0000`) devuelve el error localizado «No encontramos esa clave de licencia…» (`LicenseError.notFound`), confirmando conectividad y mapeo de errores.
  - **Novedades v1.1:** marca simplificada a **Aire** en toda la app, el bundle (`Aire.app`), el DMG/ZIP (`Aire-1.1`), la documentación y la web; selector de idioma en **Ajustes › General** con inglés principal y español, italiano, ruso, francés, alemán y chino; 170 pruebas del núcleo en verde y validación del catálogo (492 claves por idioma, sin claves faltantes ni marcadores de formato incompatibles).
  - Cierre de app de prueba de ~4,5 GB desde el panel (verificado en la iteración funcional previa con el mismo motor de procesos/cierre); el motor de cierre y la limpieza profunda se mantienen cubiertos por las pruebas del núcleo y el código de `AppModel`.
- **Capturas:** las 26 imágenes de `docs/capturas/` se generaron con el código final y datos reales del equipo en estados gratuito y Pro, claro y oscuro.
- **Pendiente de verificación real:** Polar ya está aprobada y el checkout activo; queda pendiente completar un pedido de prueba con el código de revisión 100 % del propietario para verificar recibo, clave `AIRE-…` y activación de extremo a extremo. Hasta ahora se probó la respuesta de error localizado con una clave inexistente (`LicenseError.notFound`) y el producto, beneficio, precio y checkout verificados por API.

---

## Legal y atribución

- **Titular, desarrollador y marca:** **TarsisTools** · `tarsistools@gmail.com`.
- **Copyright:** © 2026 TarsisTools. Todos los derechos reservados. La publicación del código no autoriza su redistribución comercial por terceros.
- **Documentos:** [EULA](legal/EULA.md) · [Términos de venta](legal/TermsOfSale.md) · [Política de reembolsos](legal/RefundPolicy.md) · [Privacidad](legal/PrivacyPolicy.md) · [Avisos de terceros](legal/ThirdPartyNotices.md).
- **Terceros:** Apple y macOS (frameworks, SF Symbols, fuentes del sistema, utilidad `purge`); Polar Software, Inc. (Merchant of Record y licencias); GitHub y Cloudflare (alojamiento). No hay dependencias de código abierto de terceros en la App.

---

## Limitaciones y distribución

- **Firma ad-hoc, sin notarizar.** Para distribuir sin avisos de Gatekeeper: sustituir la firma de `build.sh` por una identidad `Developer ID Application`, activar hardened runtime si procede, notarizar con `notarytool` y grapar el ticket. La API histórica de Authorization Services puede requerir revisión bajo hardened runtime; `PurgeService` la aísla en un único archivo para sustituirla por un helper privilegiado si se distribuye en la Mac App Store.
- **Polar está aprobada y el checkout activo**; la compra real de prueba sigue pendiente de ejecutar por el propietario.
- **La inactividad se mide desde que Aire observa la app inactiva**, nunca desde su fecha de lanzamiento, para evitar falsos positivos.
- **La caché no es memoria desperdiciada.** Vaciar cachés con `purge` puede no mejorar el rendimiento y no sustituye cerrar apps pesadas; Aire separa ambas acciones.
- **Inicio al iniciar sesión:** funciona mejor con la app en `/Aplicaciones`; si se ejecuta desde `dist/` o una carpeta temporal, macOS puede devolver `notFound` o pedir aprobación y Aire lo indica en Ajustes.
- **Notificaciones:** dependen del permiso del Centro de notificaciones y de que la app se ejecute desde su bundle `.app`.
- **Idioma:** interfaz disponible en inglés (principal), español, italiano, ruso, francés, alemán y chino; formatos numéricos adaptados al idioma activo y unidades binarias (GB = GiB).
- **Actualizaciones automáticas con Sparkle:** la App comprueba el feed `appcast-aire.xml` en GitHub, verifica la firma EdDSA de la actualización y la instala sola; «Buscar actualizaciones…» está en el menú y en Ajustes › Acerca de. Las nuevas versiones se publican en GitHub Releases, en Polar y en la web de TarsisTools.

---

<p align="center">Hecho con Swift, SwiftUI y AppKit para macOS.<br><strong>Aire</strong> · © 2026 <strong>TarsisTools</strong> · Sin telemetría, sin cuentas, 100 % local.</p>
