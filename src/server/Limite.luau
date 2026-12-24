--!strict
-- Cuántas peticiones puede hacer cada jugador en una ventana de tiempo.
local Limite = {}
Limite.__index = Limite

type Datos = { maximo: number, ventana: number, usos: { [number]: { number } } }
export type Limite = typeof(setmetatable({} :: Datos, Limite))

function Limite.nuevo(maximo: number, ventana: number): Limite
	local datos: Datos = { maximo = maximo, ventana = ventana, usos = {} }
	return setmetatable(datos, Limite)
end

function Limite.permite(self: Limite, id: number, ahora: number): boolean
	local recientes = {}
	for _, instante in self.usos[id] or {} do
		if ahora - instante < self.ventana then
			table.insert(recientes, instante)
		end
	end
	self.usos[id] = recientes
	if #recientes >= self.maximo then
		return false
	end
	table.insert(recientes, ahora)
	return true
end

function Limite.olvidar(self: Limite, id: number)
	self.usos[id] = nil
end

return Limite
