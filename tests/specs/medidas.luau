--!strict
local Medidas = require("../../src/client/Medidas")
local Config = require("../../src/shared/Config")
local check = require("../check")

return {
	{
		-- Un teléfono en horizontal deja unos 300 px de alto para la interfaz.
		name = "el encabezado y el guardarropa caben en un teléfono en horizontal",
		run = function()
			local filas = #Config.categorias
			local guardarropa = filas * Medidas.fila + (filas - 1) * Medidas.separacion
			check(Medidas.altoGuardarropa(filas) == guardarropa)
			local total = Medidas.encabezado + guardarropa
			check(total <= 270, `ocupan {total} px`)
		end,
	},
}
