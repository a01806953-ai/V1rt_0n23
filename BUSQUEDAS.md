# Resultados de las búsquedas (23 de diciembre de 2026)

Búsquedas y filtros: ver [CLAUDE.md](CLAUDE.md). Las estrellas y fechas son las de ese día.

| Necesidad | Repo | Estrellas | Último cambio | Licencia | Veredicto |
|---|---|---|---|---|---|
| Rondas y votación | [Provokke/muster](https://github.com/Provokke/muster) | 0 | 2026-11-22 | MIT | **Recomendado.** Vota mapas; hay que adaptarlo para votar outfits |
| Rondas | [jacobkozin/roblox-systems](https://github.com/jacobkozin/roblox-systems) | 0 | 2026-11-18 | MIT | Alternativa; también trae tienda y guardado |
| Interfaz | [centau/vide](https://github.com/centau/vide) | 378 | 2026-10-26 | MIT | **Recomendado** |
| Interfaz | [dphfox/Fusion](https://github.com/dphfox/Fusion) | 840 | 2026-02-02 | MIT | Alternativa (salió en la búsqueda ampliada) |
| Interfaz | [SirMallard/Iris](https://github.com/SirMallard/Iris) | 377 | 2026-10-19 | MIT | Alternativa, de estilo inmediato |
| Guardar datos | [MadStudioRoblox/ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) | 386 | 2025-07-31 | Apache-2.0 | **Aprobado** por el dueño como excepción al filtro de 12 meses (commit revisado `45c9847`) |
| Utilidades | [Sleitnick/RbxUtil](https://github.com/Sleitnick/RbxUtil) | 489 | 2026-11-21 | MIT | Opcional (repo conocido, fuera de las búsquedas) |
| Avatar y catálogo | (ninguno) | | | | 0 resultados. Usar las APIs oficiales de Roblox |

## Descartados
- EmeraldSlash/SessionLocker y mendezingridvanessa85-blip/EconomyService: sin licencia visible.
- Coffilhg/ProfileStoreV3-Prototype: su README dice que aún no se recomienda para juegos.
- blazecraft-studio/roblox-systems-portfolio: sin licencia visible.

## Búsqueda ampliada de avatar
`roblox avatar language:Luau archived:false` dio 11 resultados. No se revisaron.

## Revisión de código
Fue una búsqueda automática de `require(<número>)`, `loadstring`, `getfenv` y
llamadas web en los finalistas. **No es una lectura completa**: hacerla antes de
instalar.

- No apareció `require(<número>)` ni `loadstring`.
- Fusion usa `getfenv` solo en sus pruebas.
- RbxUtil tiene una llamada web en un generador de `server-region`, que descarga
  una lista de aeropuertos. No instalar ese módulo.
- muster trae un archivo `demo/muster.rbxl` que no se revisó.
