# Arquitectura

## Capas

```
features  →  providers  →  data  →  domain
   └────────── core ──────────────────┘
```

- **`domain/`**: modelos (`Movement`, `Account`, `Debt`, `Goal`, `Space`…) y lógica pura (`lib/domain/logic`): saldos, resúmenes, presupuestos, extractos de tarjeta, repartos y balances de espacios. No depende de Flutter ni de Firebase y se prueba con tests de Dart.
- **`data/`**: acceso a datos. `Repository<T>` es una interfaz con dos implementaciones: `FirestoreRepository` y `MemoryRepository` (tests y demostración). Cada modelo trae su `DocCodec` para convertir entre documento y objeto. Los espacios tienen su propia interfaz (`SpacesRepository`), porque no cuelgan del usuario. Los servicios de sesión y perfil también son interfaces con versión real y falsa.
- **`providers/`**: Riverpod 3 sin generación de código (`Notifier`, `AsyncNotifier`, `StreamProvider`). `providers.dart` expone los flujos de datos y la sesión; `actions.dart`, `finance_actions.dart` y `space_actions.dart` agrupan las operaciones (crear, borrar, traspasar, repartir…).
- **`features/`**: pantallas, una carpeta por sección. Leen providers y llaman a acciones; no hablan con Firestore.
- **`core/`**: lo común: tema y tokens de color, cálculo de contraste, tipografía, widgets de base, gráficas, portadas, formato de importes y fechas, y las utilidades de movimiento (entrada de bloques, contadores, pulsación).

## Estado y datos

Todo el estado viene de providers. Los repositorios emiten la lista completa cada vez que cambia (también con escrituras locales aún sin confirmar). `repositoriesProvider` y `spacesRepositoryProvider` son los puntos donde la demostración y los tests sustituyen Firestore por memoria.

Reglas que se respetan en todo el código:

- Importes siempre en céntimos enteros (`int`).
- Fechas como texto `AAAA-MM-DD`, en hora local.
- Los campos opcionales se omiten al guardar; nunca se escribe `null`.
- Los nombres de campo son los de la web: si uno cambia, cambia en las dos apps.

## Rutas

La navegación usa go_router con un `StatefulShellRoute` de cuatro pestañas (Resumen, Movimientos, Espacios y Más), cada una con su propio navegador. La barra flotante y el botón + pertenecen al shell.

Todo lo que sea crear, añadir o editar se abre en el **navegador raíz**, por encima del shell:

- las hojas (`showAppSheet`, selectores, nuevo movimiento) usan `useRootNavigator: true`;
- las pantallas completas (perfil, detalle de deuda) son rutas fuera del shell o se empujan en el navegador raíz.

Así la barra flotante queda cubierta y sin pulsar mientras algo de ese tipo está abierto, y al cerrarlo la pestaña de debajo no cambia. El margen inferior depende de si hay barra: `contentBottomMargin` (pantallas de pestaña y listas que se ven con ella) y `sheetBottomMargin` (hojas: área segura del sistema o teclado, más 16 dp).

La redirección de sesión vive en el router: sin sesión solo se llega a `/auth` y `/signup`.

## Modelo de datos y web

La app comparte el proyecto de Firebase y los datos con la web:

- `users/{uid}` y sus colecciones (`transactions`, `accounts`, `categories`, `budgets`, `debts`, `goals`, `recurring`): datos personales, solo accesibles por su dueño.
- `spaces/{id}` y su subcolección `expenses`: espacios compartidos, con miembros e invitaciones por correo. Un movimiento personal enlazado a un gasto compartido guarda `spaceId` y `spaceExpenseId`.

El detalle de campos está en [modelo-firestore.md](modelo-firestore.md). Las reglas de seguridad no se definen en este repositorio: se gestionan en el de la web (ver [firebase.md](firebase.md)).

## Tema y diseño

`AppColors` (extensión del tema) reúne todos los colores, claros y oscuros, y el acento elegido por el usuario. El texto sobre fondos de color (cuentas, tarjetas, portadas, cabecera) se calcula con `readableOn` para cumplir un contraste mínimo de 4,5:1. Con «reducir movimiento» del sistema activo, las animaciones se sustituyen por un desvanecido corto.

## Arranques

- `main_pro.dart`: inicializa Firebase y arranca con los servicios reales.
- `main_dev.dart`: sustituye sesión, perfil, repositorios y espacios por versiones en memoria con datos ficticios (`lib/dev/`). No toca Firebase ni la red.
