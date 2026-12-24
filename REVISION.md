# Revisión del código copiado (23 de diciembre de 2026)

Se leyeron completos todos los archivos `.luau` de `vendor/`. Fue una lectura
del código fuente; **nada se ha probado dentro de Roblox Studio**.

## Resultado

| Librería | Commit | Licencia | ¿Se incluye? |
|---|---|---|---|
| ProfileStore | `45c9847cbcf1fc260369c50eb335aba7c35aecdd` | Apache-2.0 | Sí |
| vide | `62d6750b2eb59a9e96c9b2be70fe9059656b123a` | MIT | Sí |
| muster (solo rondas) | `98803baddfe8122b53c9c4ffc9b5b9fa3836b072` | MIT | Sí |

En ninguno aparece `require(<número>)`, `loadstring`, `getfenv`, `setfenv`,
llamadas web a servidores externos ni código ofuscado.

`vendor/SHA256SUMS` guarda la huella de cada archivo copiado, para detectar
cambios.

La primera versión del juego solo mete **vide** en el lugar. ProfileStore y
muster quedan en `vendor/`, sin usarse.

## ProfileStore (guardar datos)

`ProfileStore.luau`, un solo archivo de 2,242 líneas. Guarda un perfil por
jugador y bloquea la sesión para que dos servidores no lo escriban a la vez.

- **Servicios que usa** (líneas 316-319): `DataStoreService`, `MessagingService`,
  `HttpService` y `RunService`. Todos son de Roblox.
- **`HttpService`** solo genera identificadores (`GenerateGUID`, línea 1431). No
  hace peticiones web.
- **`MessagingService`** (líneas 1340, 1585 y 1711) solo avisa a otros
  servidores del mismo juego.
- **Cuidado en Studio** (línea 2080): si activas el acceso a las API en Studio,
  escribe una clave de prueba y después **usa los datos reales del juego**. Para
  pruebas usa `ProfileStore.Mock` o un juego aparte.
- **Detalle menor** (líneas 1272-1275): `Mock:StartSessionAsync` ignora el
  argumento `params`.
- **Privacidad:** al usarlo, llama `AddUserId` (línea 1096) con cada jugador y
  usa `RemoveAsync` (línea 1809) si piden borrar sus datos.

## vide (interfaz)

`init.luau` y 27 archivos en `src/`. Crea interfaces que se actualizan solas
cuando cambian los datos.

- No usa servicios, salvo `RunService.Heartbeat` para las animaciones
  (`src/lib.luau`, línea 47). Úsalo en el cliente.
- Crea objetos de Roblox con `Instance.new` (`src/create.luau`, línea 10).
- `apply.luau`, `cleanup.luau`, `create.luau` y `defaults.luau` mencionan
  `require "../test/mock"`. Solo se ejecutaría fuera de Roblox (cuando no existe
  `Instance`, `Enum` o `Color3`), y ese archivo no se copió.

## muster (rondas y votación)

Se copiaron `Vote.luau`, `Machine.luau`, `Teams.luau` y `WinConditions.luau`,
con sus pruebas. No tienen ningún `require` ni usan servicios de Roblox.

`Teams.luau` y `WinConditions.luau` no estaban en la lista original: se
agregaron porque la prueba de `Machine.luau` los necesita. Vienen del mismo repo
y commit.

### Qué cambiar para votar outfits

`Vote.luau` sirve como base: las opciones son textos, así que pueden ser el
identificador de cada concursante. Falta:

1. **Impedir votar por uno mismo.** `Vote.cast` hoy solo revisa que el número
   exista.
2. **Quitar a quien se sale.** `Vote.drop` borra su voto, pero no lo quita de las
   opciones.
3. **Ocultar el conteo** hasta el final, para que no influya en los demás.
4. **Llamar `winner()` una sola vez.** Cada llamada avanza el desempate
   aleatorio y puede dar otro ganador.
5. **Decidir qué pasa sin votos.** Hoy elige un ganador al azar.

`Machine.luau` está hecho para mapas y equipos (votar mapa, cargar, jugar). El
juego de moda necesita vestirse, desfilar, votar y premiar, así que **conviene
usarlo como ejemplo y no tal cual**.
