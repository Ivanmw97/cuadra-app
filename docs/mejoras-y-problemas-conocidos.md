# Mejoras y problemas conocidos

Registro vivo de lo pendiente en Cuadra móvil. Cada entrada lleva un identificador estable para citarla en commits y en el [CHANGELOG](../CHANGELOG.md).

- **Estado**: `abierto`, `en curso`, `hecho` (se mueve al final con la versión en que se resolvió) o `descartado`.
- **Prioridad**: `alta` (bloquea publicar o usar datos reales), `media`, `baja`.

Última actualización: 2026-12-26.

## Problemas conocidos

| ID | Prioridad | Estado | Descripción |
|----|-----------|--------|-------------|
| P-01 | alta | abierto | La versión real (`main_pro`) no se ha probado de extremo a extremo con Firebase. Falta comparar el formato de las colecciones (`users/{uid}/...` y `spaces`) con el de la web y comprobar que un dato creado en un lado aparece en el otro. Hacerlo solo con una cuenta de pruebas. |
| P-02 | alta | abierto | El acceso con Google en Android necesita registrar las huellas SHA-1 y SHA-256 de la app en Firebase. |
| P-03 | media | abierto | «términos» y «privacidad» en el registro no abren nada: faltan las URLs. |
| P-04 | media | abierto | Fuera de Acceso y Registro, la escala de texto del sistema está limitada a 0,9–1,15. Revisar por accesibilidad. |
| P-05 | media | abierto | Space Grotesk e Inter se descargan por red con `google_fonts`. Empaquetarlas como assets para que la app no dependa de la conexión. |
| P-06 | media | abierto | La intro continua (pantalla de carga hasta Acceso) no se ha verificado en dispositivo: empalme nativo a Flutter sin parpadeo, tamaño del icono en Android 12 o superior y arranque en iOS. |
| P-07 | media | abierto | La app no se ha probado en iPhone: zonas seguras, teclado, gesto de volver deslizando y pantallas pequeñas. |
| P-08 | baja | abierto | El glifo de Google es provisional. Sustituirlo por el recurso oficial antes de publicar en tiendas. |
| P-09 | media | abierto | App Store exige ofrecer «Iniciar sesión con Apple» (u otra opción equivalente) si la app ofrece acceso con Google. Decidir antes de publicar en iOS. |

## Mejoras pendientes

| ID | Prioridad | Estado | Descripción |
|----|-----------|--------|-------------|
| M-01 | media | abierto | Espacios: repartos más allá de partes iguales. |
| M-02 | media | abierto | Gastos fijos. |
| M-03 | media | abierto | Liquidación automática de espacios, idempotente. |
| M-04 | media | abierto | Ajustes y datos: importación y exportación. |
| M-05 | baja | abierto | Alta rápida de movimientos y exportación. |
| M-06 | baja | abierto | Foto de perfil subida desde el móvil. |
| M-07 | media | abierto | Preparar las tiendas: fichas, capturas, política de privacidad y revisión de permisos. |
| M-08 | baja | abierto | Entornos separados (flavors) para desarrollo y producción. |
| M-09 | baja | abierto | Integración continua con `flutter analyze` y `flutter test`. |
| M-10 | baja | abierto | Protección de la rama `main` en GitHub. |
| M-11 | baja | abierto | Capturas en el README. |
| M-12 | baja | abierto | Evaluar apps complementarias para Wear OS y watchOS. |

## Decisiones abiertas

- Licencia del repositorio (ahora no tiene).
- Correo de Git visible en los commits públicos: mantenerlo o usar el correo `noreply` de GitHub (requiere reescribir el historial).
- Destino de «términos» y «privacidad» (ver P-03).
- «Iniciar sesión con Apple» (ver P-09).

## Resueltos

| ID | Versión | Descripción |
|----|---------|-------------|
| — | — | Aún no hay versiones publicadas. |
