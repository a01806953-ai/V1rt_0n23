--!strict
-- Une la ronda con los jugadores. Lo propio de Roblox lo hace el `mundo` que recibe,
-- y por eso se puede probar fuera de Studio.
local Limite = require("./Limite")

export type Outfit = { [string]: number }
export type Puesto = { nombre: string, promedio: number, lugar: number }
export type Estado = {
	fase: string,
	tema: string?,
	restante: number,
	enPasarela: number?,
	nombreEnPasarela: string?,
	compite: boolean,
	outfit: Outfit,
	miVoto: number?,
	podio: { Puesto }?,
}
-- Ninguna de estas funciones debe suspender.
export type Mundo = {
	vestir: (id: number, outfit: Outfit) -> (),
	subir: (id: number) -> (),
	bajar: (id: number) -> (),
	restaurar: (id: number) -> (),
	enviar: (id: number, estado: Estado) -> (),
}
export type Dependencias = {
	Ronda: any,
	config: any,
	azar: (number) -> number,
	mundo: Mundo,
	avisar: ((string) -> ())?,
}

local Partida = {}
Partida.__index = Partida

type Datos = {
	config: any,
	ronda: any,
	mundo: Mundo,
	avisar: (string) -> (),
	limite: Limite.Limite,
	nombres: { [number]: string },
	outfits: { [number]: Outfit },
	-- La categoría de la última prenda puesta, para quitarla si no carga.
	ultima: { [number]: string },
	-- A quién se le cambió la ropa y hay que devolverle su avatar.
	vestidos: { [number]: boolean },
	podio: { Puesto }?,
}
export type Partida = typeof(setmetatable({} :: Datos, Partida))

function Partida.nueva(deps: Dependencias): Partida
	local datos: Datos = {
		config = deps.config,
		ronda = deps.Ronda.nueva(deps.config, deps.azar),
		mundo = deps.mundo,
		avisar = deps.avisar or function(mensaje: string)
			warn(mensaje)
		end,
		limite = Limite.nuevo(deps.config.peticionesPorSegundo, 1),
		nombres = {},
		outfits = {},
		ultima = {},
		vestidos = {},
		podio = nil,
	}
	return setmetatable(datos, Partida)
end

-- Un fallo del mundo (por ejemplo, una prenda que no carga) no debe detener la ronda.
local function pedir(self: Partida, accion: string, funcion: any, ...: any)
	local ok, err = pcall(funcion, ...)
	if not ok then
		self.avisar(`no se pudo {accion}: {tostring(err)}`)
	end
end

local function enviarA(self: Partida, id: number, ahora: number)
	local estado = self.ronda:estado(ahora)
	pedir(self, "enviar", self.mundo.enviar, id, {
		fase = estado.fase,
		tema = estado.tema,
		restante = estado.restante,
		enPasarela = estado.enPasarela,
		nombreEnPasarela = if estado.enPasarela then self.nombres[estado.enPasarela] else nil,
		compite = self.ronda:compite(id),
		outfit = table.clone(self.outfits[id] or {}),
		miVoto = self.ronda:voto(id),
		podio = if estado.fase == "Resultados" then self.podio else nil,
	})
end

local function vestirEnMundo(self: Partida, id: number)
	self.vestidos[id] = true
	pedir(self, "vestir", self.mundo.vestir, id, table.clone(self.outfits[id] or {}))
end

local function restaurarTodos(self: Partida)
	for id in self.vestidos do
		pedir(self, "restaurar", self.mundo.restaurar, id)
	end
	self.vestidos = {}
	self.outfits = {}
	self.ultima = {}
end

-- Ejecuta un cambio en la ronda y reacciona a lo que haya cambiado.
local function aplicar(self: Partida, ahora: number, cambio: () -> ())
	local faseAntes: string, turnoAntes: number? = self.ronda.fase, self.ronda:enPasarela()
	cambio()
	local fase: string, turno: number? = self.ronda.fase, self.ronda:enPasarela()
	if fase == faseAntes and turno == turnoAntes then
		return
	end

	if turnoAntes and turnoAntes ~= turno and self.nombres[turnoAntes] then
		pedir(self, "bajar", self.mundo.bajar, turnoAntes)
	end

	if fase ~= faseAntes then
		if fase == "Tema" or fase == "Espera" then
			restaurarTodos(self)
		elseif fase == "Vestirse" then
			for id in self.nombres do
				if self.ronda:compite(id) then
					self.outfits[id] = {}
					vestirEnMundo(self, id)
				end
			end
		elseif fase == "Resultados" then
			local podio: { Puesto } = {}
			for _, puesto in self.ronda:estado(ahora).podio or {} do
				table.insert(podio, {
					nombre = self.nombres[puesto.id],
					promedio = puesto.promedio,
					lugar = puesto.lugar,
				})
			end
			self.podio = podio
		end
	end

	if turno and turno ~= turnoAntes then
		pedir(self, "subir", self.mundo.subir, turno)
	end

	for id in self.nombres do
		enviarA(self, id, ahora)
	end
end

function Partida.entrar(self: Partida, id: number, nombre: string, ahora: number)
	self.nombres[id] = nombre
	aplicar(self, ahora, function()
		self.ronda:entrar(id)
	end)
end

function Partida.salir(self: Partida, id: number, ahora: number)
	-- Se olvida antes, para no pedirle nada al mundo sobre alguien que ya no está.
	self.nombres[id] = nil
	self.outfits[id] = nil
	self.ultima[id] = nil
	self.vestidos[id] = nil
	self.limite:olvidar(id)
	aplicar(self, ahora, function()
		self.ronda:salir(id, ahora)
	end)
end

function Partida.avanzar(self: Partida, ahora: number)
	aplicar(self, ahora, function()
		self.ronda:avanzar(ahora)
	end)
end

-- El cliente avisa que ya puede recibir el estado.
function Partida.listo(self: Partida, id: number, ahora: number)
	if self.nombres[id] and self.limite:permite(id, ahora) then
		enviarA(self, id, ahora)
	end
end

function Partida.reaparecio(self: Partida, id: number, _ahora: number)
	if self.vestidos[id] then
		vestirEnMundo(self, id)
	end
	if self.ronda:enPasarela() == id then
		pedir(self, "subir", self.mundo.subir, id)
	end
end

-- `prenda == nil` quita la de esa categoría.
function Partida.vestir(self: Partida, id: number, categoria: any, prenda: any, ahora: number): boolean
	if not self.nombres[id] or not self.limite:permite(id, ahora) then
		return false
	end
	if self.ronda.fase ~= "Vestirse" or not self.ronda:compite(id) then
		return false
	end
	if type(categoria) ~= "string" then
		return false
	end
	local permitidas = self.config.guardarropa[categoria]
	if not permitidas then
		return false
	end
	if prenda ~= nil and (type(prenda) ~= "number" or not table.find(permitidas, prenda)) then
		return false
	end
	local outfit = self.outfits[id] or {}
	outfit[categoria] = prenda
	self.outfits[id] = outfit
	self.ultima[id] = if prenda then categoria else nil
	vestirEnMundo(self, id)
	enviarA(self, id, ahora)
	return true
end

-- El mundo no pudo aplicar el outfit: se quita lo último que se puso y se vuelve a intentar.
function Partida.falloRopa(self: Partida, id: number, ahora: number)
	local categoria, outfit = self.ultima[id], self.outfits[id]
	if not categoria or not outfit or not self.vestidos[id] then
		return
	end
	self.ultima[id] = nil
	outfit[categoria] = nil
	vestirEnMundo(self, id)
	enviarA(self, id, ahora)
end

function Partida.calificar(self: Partida, id: number, objetivo: any, estrellas: any, ahora: number): boolean
	if not self.nombres[id] or not self.limite:permite(id, ahora) then
		return false
	end
	if type(objetivo) ~= "number" or not self.ronda:calificar(id, objetivo, estrellas) then
		return false
	end
	enviarA(self, id, ahora)
	return true
end

return Partida
