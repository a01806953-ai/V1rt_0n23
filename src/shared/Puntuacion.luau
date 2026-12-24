--!strict
-- Calificaciones de una ronda. No usa servicios de Roblox.
export type Puesto = { id: number, promedio: number, lugar: number }

local Puntuacion = {}
Puntuacion.__index = Puntuacion

export type Puntuacion = typeof(setmetatable({} :: { votos: { [number]: { [number]: number } } }, Puntuacion))

function Puntuacion.nueva(): Puntuacion
	-- votos[objetivo][juez] = estrellas
	return setmetatable({ votos = {} }, Puntuacion)
end

function Puntuacion.calificar(self: Puntuacion, juez: number, objetivo: number, estrellas: any): boolean
	if juez == objetivo or type(estrellas) ~= "number" then
		return false
	end
	-- Esta forma también rechaza NaN, que no cumple ninguna comparación.
	if not (estrellas >= 1 and estrellas <= 5 and estrellas % 1 == 0) then
		return false
	end
	local recibidos = self.votos[objetivo]
	if not recibidos then
		recibidos = {}
		self.votos[objetivo] = recibidos
	end
	recibidos[juez] = estrellas
	return true
end

function Puntuacion.voto(self: Puntuacion, juez: number, objetivo: number): number?
	local recibidos = self.votos[objetivo]
	return if recibidos then recibidos[juez] else nil
end

function Puntuacion.quitar(self: Puntuacion, id: number)
	self.votos[id] = nil
	for _, recibidos in self.votos do
		recibidos[id] = nil
	end
end

-- Lugares 1 a 3; los empates comparten lugar. Quien no tiene votos no entra.
function Puntuacion.podio(self: Puntuacion, competidores: { number }): { Puesto }
	local puestos: { Puesto } = {}
	for _, id in competidores do
		local suma, cuantos = 0, 0
		for _, estrellas in self.votos[id] or {} do
			suma += estrellas
			cuantos += 1
		end
		if cuantos > 0 then
			table.insert(puestos, { id = id, promedio = suma / cuantos, lugar = 0 })
		end
	end
	table.sort(puestos, function(a, b)
		if a.promedio ~= b.promedio then
			return a.promedio > b.promedio
		end
		return a.id < b.id
	end)

	local podio: { Puesto } = {}
	for i, puesto in puestos do
		local anterior = podio[i - 1]
		puesto.lugar = if anterior and anterior.promedio == puesto.promedio then anterior.lugar else i
		if puesto.lugar > 3 then
			break
		end
		table.insert(podio, puesto)
	end
	return podio
end

return Puntuacion
