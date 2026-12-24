--!strict
local Desfile = require("../../src/client/Desfile")
local check = require("../check")

local function preparar()
	local llamadas: { string } = {}
	local ahora = 0
	local humanoide = {
		MoveTo = function(_, destino: string)
			table.insert(llamadas, `ir {destino}`)
		end,
		Move = function(_, direccion: string)
			table.insert(llamadas, `mover {direccion}`)
		end,
	}
	local desfile = Desfile.nuevo({
		controles = {
			Disable = function()
				table.insert(llamadas, "apagar")
			end,
			Enable = function()
				table.insert(llamadas, "encender")
			end,
		},
		humanoide = function()
			return humanoide
		end,
		recorrido = function()
			return "inicio", "final"
		end,
		reloj = function()
			return ahora
		end,
		quieto = "nada",
	})
	local t = {}
	t.desfile, t.llamadas = desfile, llamadas
	function t.en(instante: number)
		ahora = instante
		desfile:paso()
		return llamadas[#llamadas]
	end
	return t
end

return {
	{
		name = "al desfilar apaga los controles y camina ida y vuelta",
		run = function()
			local t = preparar()
			t.desfile:actualizar(true)
			check(t.llamadas[1] == "apagar")
			check(t.en(0) == "ir final")
			check(t.en(4.9) == "ir final")
			check(t.en(5) == "ir inicio")
		end,
	},
	{
		name = "al terminar detiene la caminata y devuelve los controles",
		run = function()
			local t = preparar()
			t.desfile:actualizar(true)
			t.en(1)
			t.desfile:actualizar(false)
			check(t.llamadas[#t.llamadas - 1] == "mover nada")
			check(t.llamadas[#t.llamadas] == "encender")
			local cuantas = #t.llamadas
			t.en(2)
			check(#t.llamadas == cuantas, "siguió caminando")
		end,
	},
	{
		name = "sin turno no toca los controles",
		run = function()
			local t = preparar()
			t.desfile:actualizar(false)
			t.en(1)
			check(#t.llamadas == 0)
		end,
	},
	{
		name = "repetir el mismo estado no reinicia la caminata",
		run = function()
			local t = preparar()
			t.desfile:actualizar(true)
			t.en(6)
			t.desfile:actualizar(true)
			check(t.en(7) == "ir final", "la primera vuelta cuenta desde el primer paso")
			check(t.en(11) == "ir inicio")
		end,
	},
}
