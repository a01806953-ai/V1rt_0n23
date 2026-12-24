--!strict
-- Esperas con límite. `paso` es lo que deja pasar tiempo (task.wait en Roblox).
local Espera = {}

function Espera.hasta(condicion: () -> boolean, paso: () -> (), maximo: number): boolean
	for _ = 1, maximo do
		if condicion() then
			return true
		end
		paso()
	end
	return condicion()
end

-- Roblox avisa que la apariencia cargó antes de meter el personaje al mundo y de llevarlo
-- al spawn. Se espera a que esté en el mundo y un paso más.
function Espera.aparicion(
	enMundo: () -> boolean,
	vigente: () -> boolean,
	paso: () -> (),
	maximo: number
): boolean
	local listo = Espera.hasta(function()
		return enMundo() or not vigente()
	end, paso, maximo)
	if not listo then
		return false
	end
	paso()
	return enMundo() and vigente()
end

return Espera
