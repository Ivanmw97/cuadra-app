# Changelog

Todos los cambios relevantes de Cuadra móvil se anotan aquí. El formato sigue [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y las versiones siguen [versionado semántico](https://semver.org/lang/es/).

Lo pendiente y los problemas conocidos están en [docs/mejoras-y-problemas-conocidos.md](docs/mejoras-y-problemas-conocidos.md).

## [Sin publicar]

## [0.2.1] - 2026-12-26

### Añadido

- Galería de capturas de iPhone y Android, en claro y oscuro, y README nuevo con imagen de portada.
- Utilidades para generar las capturas en `tool/capturas/`.

### Cambiado

- La demostración usa nombres, correos y personas ficticios.
- iOS: plataforma mínima fijada en 15.0 en el `Podfile`, necesaria para compilar con Xcode 27, e integración de CocoaPods en el proyecto.

### Corregido

- Contraste del texto de la tarjeta Visa en Deudas con tema claro.
- Raya duplicada sobre el título al abrir la hoja de nuevo movimiento.

## [0.2.0] - 2026-12-26

### Añadido

- Pantalla de carga e intro de acceso unidas en una sola animación continua: el logo viaja desde el centro hasta su sitio en Acceso y el fondo verde se retira. Se reproduce en cada arranque sin sesión y respeta la opción de reducir movimiento.
- Tarjetas flotantes decorativas en Acceso («Ingreso» y «Café»), con vaivén suave que se detiene con la app en segundo plano.
- Icono de la pantalla de carga de Android 12 o superior ajustado al tamaño visible del sistema, en claro y oscuro.

### Cambiado

- Acceso y Registro rediseñados con un estilo claro y sereno: titular grande, campos con etiqueta flotante y halo de foco, botón principal oscuro y acceso con Google.
- Los dos formularios se adaptan al contenido real de cada pantalla: reparten el espacio sobrante, anclan el pie abajo y solo comprimen tamaños o hacen scroll cuando hace falta. Probados con zonas seguras de iPhone y Android, texto grande, tablets y modo horizontal.
- La hoja de recuperar contraseña usa los mismos campos y botón que Acceso.
- Registro: el botón de volver respeta la zona segura superior y el círculo decorativo ya no cruza el titular.

### Eliminado

- La intro anterior de Acceso (panel verde con letras, anillos y monedas).

## [0.1.0] - 2026-12-26

Primera versión de la app móvil, con las mismas funciones de datos que la web.

### Añadido

- Acceso con correo y contraseña, Google, recuperación de contraseña, registro y bienvenida inicial.
- Resumen con saldo y su evolución, ingresos y gastos del mes y últimos movimientos.
- Movimientos agrupados por días, con filtros (todos, míos, de espacios, tipo, categoría, cuenta y mes), búsqueda, alta con teclado numérico propio, descripción visible, edición y traspasos entre cuentas.
- Cuentas en tarjetas apiladas, con saldo, movimiento del mes y último apunte; traspasos y archivado.
- Deudas (tarjetas de crédito y préstamos) y metas de ahorro con portada, aportaciones y retiradas.
- Presupuestos mensuales por categoría y estadísticas por meses y por categorías.
- Espacios compartidos: gastos repartidos, saldos, pagos entre miembros e invitaciones.
- Perfil editable, cambio de contraseña, tema claro u oscuro y color de acento.
- Barra de navegación flotante con botón central de alta, que se oculta mientras hay una hoja de crear o editar abierta.
- Logotipo, iconos de la aplicación y pantalla de arranque nativa.
- Modo demostración con datos ficticios en memoria, sin Firebase ni red.
- Documentación del proyecto, de la arquitectura, de Firebase y del flujo de desarrollo.
- Pruebas de dominio y de pantallas con repositorios en memoria y servicios falsos.

### Corregido

- El campo de detalle del movimiento ya no se pierde al abrir el teclado y el teclado numérico vuelve al ocultar el del sistema.
- El buscador filtra bien y se rediseñó, sin la barra negra inferior.
- Contraste de los textos sobre los colores que elige el usuario.

[Sin publicar]: https://github.com/Ivanmw97/cuadra-app/compare/v0.2.1...HEAD
[0.2.1]: https://github.com/Ivanmw97/cuadra-app/compare/v0.2.0...v0.2.1
[0.2.0]: https://github.com/Ivanmw97/cuadra-app/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/Ivanmw97/cuadra-app/releases/tag/v0.1.0
