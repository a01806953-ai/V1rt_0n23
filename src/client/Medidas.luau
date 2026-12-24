--!strict
-- Altos en píxeles. Deben caber en un teléfono en horizontal.
local Medidas = { encabezado = 56, fila = 32, separacion = 4 }

function Medidas.altoGuardarropa(filas: number): number
	return filas * Medidas.fila + (filas - 1) * Medidas.separacion
end

return Medidas
