--!strict
local Espera = require("../../src/server/Espera")
local check = require("../check")

return {
	{
		name = "espera a la condición y devuelve verdadero",
		run = function()
			local pasos = 0
			local ok = Espera.hasta(function()
				return pasos >= 3
			end, function()
				pasos += 1
			end, 50)
			check(ok and pasos == 3)
		end,
	},
	{
		name = "deja de esperar al llegar al máximo",
		run = function()
			local pasos = 0
			local ok = Espera.hasta(function()
				return false
			end, function()
				pasos += 1
			end, 50)
			check(not ok and pasos == 50)
		end,
	},
	{
		name = "un personaje cuenta un paso después de entrar al mundo",
		run = function()
			-- Roblox avisa la apariencia antes de meter el personaje y de moverlo al spawn.
			local pasos = 0
			local ok = Espera.aparicion(function()
				return pasos >= 2
			end, function()
				return true
			end, function()
				pasos += 1
			end, 50)
			check(ok and pasos == 3, `pasos: {pasos}`)
		end,
	},
	{
		name = "un personaje reemplazado mientras tanto no cuenta",
		run = function()
			local pasos = 0
			local ok = Espera.aparicion(function()
				return pasos >= 2
			end, function()
				return pasos < 2
			end, function()
				pasos += 1
			end, 50)
			check(not ok)
		end,
	},
}
