# Política de privacidad — Aire

**Versión:** 1.2 · **Fecha:** 19 de diciembre de 2026
**Responsable:** TarsisTools (`tarsistools@gmail.com`) · **Producto:** Aire para macOS

## 1. Resumen

**Aire es una aplicación local-first.** No incluye telemetría, analítica, publicidad, píxeles de seguimiento ni cuentas de usuario. No creamos perfiles sobre ti ni vendemos datos.

La App realiza únicamente estas conexiones de red: (1) cuando **tú** activas, revalidas o desactivas una licencia de la Edición Piloto, envía la clave y los datos técnicos necesarios a la API pública de licencias de **Polar Software, Inc.** (`https://api.polar.sh`); y (2) comprueba automáticamente si hay actualizaciones (o cuando pulsas «Buscar actualizaciones…») consultando el feed de **Sparkle** alojado en GitHub (`raw.githubusercontent.com`) y descargando la nueva versión desde GitHub Releases si aceptas instalarla. La comprobación de actualizaciones no envía datos personales ni identificadores. La compra se gestiona en el sitio web de TarsisTools y en el checkout de Polar.

## 2. Datos que trata la App en tu Mac

La App guarda localmente, sin enviarlos a TarsisTools:

- **Preferencias:** tema, pigmento, frecuencia de actualización, umbrales, apps ignoradas y ajustes de alertas en `UserDefaults` (`com.tarsistools.aire`).
- **Licencia:** la clave `AIRE-…` y el identificador de activación se guardan en el **Llavero de macOS** (`com.tarsistools.aire.license`). La fecha de la última validación, el estado y el correo asociado a la licencia se guardan en `UserDefaults`.
- **Cuota gratuita:** fecha del día y número de liberaciones rápidas usadas, para reiniciar la cuota a medianoche.
- **Métricas de memoria y procesos:** se leen en tiempo real del kernel y de las apps abiertas y **no se transmiten ni se guardan en disco** más allá del historial en memoria de la sesión que muestra la gráfica.

La App no accede a tus documentos, contactos, ubicación, cámara, micrófono, portapapeles ni credenciales. No requiere permisos de Accesibilidad. La limpieza de cachés ejecuta `purge` con autorización de administrador introducida en el diálogo de macOS; la App nunca ve ni almacena esa contraseña.

## 3. Datos tratados por Polar al comprar o validar una licencia

Polar Software, Inc. actúa como **Merchant of Record** y responsable independiente del tratamiento de los datos de compra. Al comprar o validar una licencia se tratan:

- **Compra:** nombre y correo electrónico, país, datos de facturación, método de pago, importe, impuestos e historial de pedidos. Los datos completos de la tarjeta los procesa el proveedor de pagos de Polar; TarsisTools no los recibe.
- **Activación y validación:** clave de licencia, identificador de la organización de Polar, etiqueta del dispositivo («Aire on macOS»), identificador de activación, dirección IP y marcas de tiempo.
- **Soporte:** los datos que decidas incluir en tus correos a `tarsistools@gmail.com`.

La App no envía a Polar el contenido de tus apps, las métricas de memoria ni tus preferencias. Polar puede tratar estos datos conforme a su propia [política de privacidad](https://polar.sh/legal/privacy).

## 4. Finalidades y bases jurídicas

| Finalidad | Datos | Base jurídica |
| --- | --- | --- |
| Gestionar la compra, facturación, impuestos y entrega de la clave | Datos de compra y de contacto | Ejecución del contrato |
| Activar, validar y desactivar la licencia y prevenir el uso fraudulento | Clave, activación, IP, dispositivo | Ejecución del contrato e interés legítimo en prevenir fraudes |
| Atender solicitudes de soporte, reembolso o garantía | Datos de contacto y pedido | Ejecución del contrato / consentimiento |
| Cumplir obligaciones legales, contables y fiscales | Datos de facturación | Obligación legal |

No se toman decisiones automatizadas con efectos jurídicos significativos ni se elaboran perfiles publicitarios.

## 5. Conservación

- **Datos locales:** permanecen en tu Mac hasta que los elimines. Puedes borrar la licencia desde **Ajustes › Licencia › Desactivar este Mac**; las preferencias se eliminan al borrar la app y sus datos (`com.tarsistools.aire`). El Llavero puede gestionarse desde la app **Acceso a Llaveros**.
- **Datos de compra en Polar:** se conservan mientras exista la relación y durante los plazos legales de conservación fiscal y contable aplicables. Polar gestiona sus propios plazos.
- **Correos de soporte:** se conservan el tiempo necesario para atender la solicitud y cumplir obligaciones legales.

## 6. Destinatarios y transferencias internacionales

- **Polar Software, Inc.** procesa pagos, impuestos, licencias y el Customer Portal como Merchant of Record.
- **Proveedores de alojamiento:** GitHub, Inc. aloja el código fuente y las descargas de la release; Cloudflare, Inc. aloja el sitio web estático de TarsisTools; Apple Inc. distribuye el sistema operativo y los servicios de notificaciones locales.
- **Autoridades:** cuando exista una obligación legal.

Algunos de estos proveedores pueden tratar datos fuera del Espacio Económico Europeo. Polar y los proveedores de alojamiento aplican sus propios mecanismos de transferencia (por ejemplo, cláusulas contractuales tipo). TarsisTools no transmite datos de compra a terceros distintos de los necesarios para operar la tienda y la licencia.

## 7. Tus derechos

Si resides en la Unión Europea, Reino Unido, Suiza, California u otra jurisdicción con leyes de privacidad aplicables, puedes ejercer los derechos de **acceso, rectificación, supresión, oposición, portabilidad, limitación y retirada del consentimiento**, así como oponerte a decisiones automatizadas. Para datos de compra o licencia tratados por Polar, puedes contactar con Polar o escribirnos a **tarsistools@gmail.com** y te ayudaremos a canalizar la solicitud. También tienes derecho a reclamar ante tu autoridad de protección de datos (en España, la Agencia Española de Protección de Datos, `www.aepd.es`).

## 8. Seguridad y menores

Aplicamos medidas razonables: la clave y el identificador de activación se guardan en el Llavero de macOS, las comunicaciones con Polar usan HTTPS y no se incluyen secretos en la App. Ningún sistema es infalible. La App no está dirigida a menores de 14 años y no recopila conscientemente datos de menores.

## 9. Cambios

Podemos actualizar esta política para reflejar cambios en la App o en la ley. La versión vigente indicará la fecha de actualización. Los cambios sustanciales se comunicarán en la web de TarsisTools.

© 2026 TarsisTools.
