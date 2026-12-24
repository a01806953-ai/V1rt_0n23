--!strict
-- Dónde empieza y dónde termina la caminata sobre la pasarela.
local Recorrido = {}

function Recorrido.puntos(pasarela: BasePart): (Vector3, Vector3)
	local mitad = pasarela.Size.Z / 2 - 2
	local altura = pasarela.Size.Y / 2
	local inicio = (pasarela.CFrame * CFrame.new(0, altura, mitad)).Position
	local final = (pasarela.CFrame * CFrame.new(0, altura, -mitad)).Position
	return inicio, final
end

return Recorrido
