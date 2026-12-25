# Cómo contribuir

1. Parte de `develop` y crea una rama corta: `feature/<nombre>` o `fix/<nombre>`.
2. Commits pequeños con el formato `tipo(ámbito): mensaje`, en español y en infinitivo, sin ticket (por ejemplo `fix(perfil): activar Guardar solo si hay cambios`).
3. Antes de abrir la solicitud de cambios:

   ```bash
   flutter analyze
   flutter test
   ```

4. Los tests usan solo repositorios en memoria y servicios falsos; nunca Firebase ni servicios reales.
5. Importes en céntimos enteros, fechas `AAAA-MM-DD`, campos opcionales omitidos (nunca `null`).
6. No cambies diseño, textos ni flujos visibles sin acordarlo. No incluyas claves, archivos de Firebase ni datos reales.

Más detalle en [docs/desarrollo.md](docs/desarrollo.md).
