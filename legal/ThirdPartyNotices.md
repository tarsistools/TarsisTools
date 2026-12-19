# Avisos de terceros y atribución — Aire

**Versión:** 1.1 · **Fecha:** 19 de diciembre de 2026 · **Titular:** TarsisTools

## 1. Titularidad de la App

Aire, su código fuente, su diseño de aviación de los años veinte, su emblema alado, su icono y su documentación son obra de **TarsisTools** y se distribuyen bajo los términos del [EULA](EULA.md). La publicación del código en GitHub tiene fines de transparencia, distribución y soporte; no convierte la App en software de código abierto ni autoriza su redistribución comercial por terceros.

## 2. Tecnologías de Apple

La App se desarrolla con tecnologías incluidas en macOS y Xcode Command Line Tools:

- **Swift, SwiftUI, AppKit, Combine, Security, ServiceManagement, UserNotifications, UniformTypeIdentifiers y Carbon**, titularidad de Apple Inc., sujetas a las licencias del SDK de Apple.
- **SF Symbols** (símbolos del sistema, entre ellos el motivo de viento del emblema): su uso está permitido en apps para plataformas Apple conforme a la licencia de SF Symbols. Los símbolos no se redistribuyen como archivos independientes.
- **Fuentes del sistema:** Futura, Copperplate, Baskerville y Avenir Next son fuentes instaladas en macOS. La App las referencia por nombre; no se incrustan ni redistribuyen archivos de fuentes.
- **Utilidad `purge`:** utilidad de línea de comandos incluida en macOS, titularidad de Apple Inc. La App la invoca previa autorización de administrador; no se redistribuye.

Apple, macOS, Mac y SF Symbols son marcas de Apple Inc. TarsisTools no está afiliada a Apple ni patrocinada por ella.

## 3. Polar como Merchant of Record

**Polar Software, Inc.** actúa como vendedor legal y Merchant of Record de la Edición Piloto: procesa pagos, calcula impuestos, emite recibos, ofrece el Customer Portal y entrega las claves de licencia. La App utiliza la API pública de licencias del Customer Portal de Polar (`api.polar.sh`) para activar, validar y desactivar claves.

Polar no forma parte de la App ni de su código; no se incluye ningún SDK, token de acceso ni secreto de Polar en el binario distribuido. El uso de Polar se rige por sus propios términos y política de privacidad.

## 4. Servicios de alojamiento y distribución

- **GitHub, Inc.** aloja el repositorio, las releases y las descargas.
- **Cloudflare, Inc.** aloja el sitio web estático de TarsisTools.
- **jsDelivr** sirve el script oficial `@polar-sh/checkout` utilizado únicamente en el sitio web, no en la App.

Estos servicios se rigen por sus propios términos.

## 5. Componentes de código abierto

La App incluye **Sparkle 2** (Sparkle Project, licencia MIT) para comprobar e instalar actualizaciones automáticas; el marco y su licencia se distribuyen con la App en `Sparkle.framework`. No utiliza Electron, gestores de paquetes ni librerías de análisis. El resto del código de la App y de su núcleo `AireCore` es propio de TarsisTools, salvo las APIs del sistema operativo mencionadas.

## 6. Datos de mercado y marcas de terceros

La documentación de producto puede mencionar funciones habituales del sector de utilidades de memoria para Mac. Aire es una implementación independiente con marca, diseño, código y documentación propios. Cualquier marca de terceros citada pertenece a su respectivo titular y se menciona únicamente con fines informativos o comparativos, sin implicar patrocinio ni afiliación.

## 7. Contacto

**TarsisTools** · `tarsistools@gmail.com` · https://github.com/tarsistools

© 2026 TarsisTools. Todos los derechos reservados.
