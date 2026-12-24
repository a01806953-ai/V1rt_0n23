--!strict
-- Fases de la ronda. No usa servicios de Roblox: el tiempo y el azar llegan de fuera.
local Puntuacion = require("./Puntuacion")

export type Fase = "Espera" | "Tema" | "Vestirse" | "Pasarela" | "Resultados"
export type Config = {
	minJugadores: number,
	maxCompetidores: number,
	duracion: { Tema: number, Vestirse: number, Pasarela: number, Resultados: number },
	temas: { string },
}
export type Estado = {
	fase: Fase,
	tema: string?,
	restante: number,
	enPasarela: number?,
	podio: { Puntuacion.Puesto }?,
}

local Ronda = {}
Ronda.__index = Ronda

type Datos = {
	config: Config,
	azar: (number) -> number,
	fase: Fase,
	jugadores: { number },
	competidores: { number },
	orden: { number },
	indice: number,
	tema: string?,
	temaAnterior: string?,
	finEn: number,
	puntuacion: Puntuacion.Puntuacion,
	podio: { Puntuacion.Puesto }?,
}
export type Ronda = typeof(setmetatable({} :: Datos, Ronda))

-- azar(n) devuelve un entero de 1 a n.
function Ronda.nueva(config: Config, azar: (number) -> number): Ronda
	local datos: Datos = {
		config = config,
		azar = azar,
		fase = "Espera",
		jugadores = {},
		competidores = {},
		orden = {},
		indice = 0,
		tema = nil,
		temaAnterior = nil,
		finEn = 0,
		puntuacion = Puntuacion.nueva(),
		podio = nil,
	}
	return setmetatable(datos, Ronda)
end

function Ronda.enPasarela(self: Ronda): number?
	return if self.fase == "Pasarela" then self.orden[self.indice] else nil
end

local function aEspera(self: Ronda)
	self.fase = "Espera"
	self.tema = nil
	self.competidores = {}
	self.orden = {}
	self.podio = nil
end

local function empezarTema(self: Ronda, ahora: number)
	local opciones = {}
	for _, tema in self.config.temas do
		if tema ~= self.temaAnterior then
			table.insert(opciones, tema)
		end
	end
	self.tema = opciones[self.azar(#opciones)]
	self.temaAnterior = self.tema

	self.competidores = {}
	for i = 1, math.min(#self.jugadores, self.config.maxCompetidores) do
		table.insert(self.competidores, self.jugadores[i])
	end
	self.puntuacion = Puntuacion.nueva()
	self.podio = nil
	self.fase = "Tema"
	self.finEn = ahora + self.config.duracion.Tema
end

local function empezarResultados(self: Ronda, ahora: number)
	self.podio = self.puntuacion:podio(self.competidores)
	self.fase = "Resultados"
	self.finEn = ahora + self.config.duracion.Resultados
end

local function empezarPasarela(self: Ronda, ahora: number)
	self.orden = table.clone(self.competidores)
	for i = #self.orden, 2, -1 do
		local j = self.azar(i)
		self.orden[i], self.orden[j] = self.orden[j], self.orden[i]
	end
	self.indice = 1
	if #self.orden == 0 then
		empezarResultados(self, ahora)
		return
	end
	self.fase = "Pasarela"
	self.finEn = ahora + self.config.duracion.Pasarela
end

function Ronda.entrar(self: Ronda, id: number)
	if not table.find(self.jugadores, id) then
		table.insert(self.jugadores, id)
	end
end

function Ronda.salir(self: Ronda, id: number, ahora: number)
	local posicion = table.find(self.jugadores, id)
	if not posicion then
		return
	end
	table.remove(self.jugadores, posicion)
	self.puntuacion:quitar(id)

	if self.fase == "Espera" then
		return
	end
	if #self.jugadores < self.config.minJugadores then
		aEspera(self)
		return
	end

	local competidor = table.find(self.competidores, id)
	if competidor then
		table.remove(self.competidores, competidor)
	end

	local turno = table.find(self.orden, id)
	if self.fase == "Pasarela" and turno then
		table.remove(self.orden, turno)
		if turno < self.indice then
			self.indice -= 1
		elseif turno == self.indice then
			if self.orden[self.indice] then
				self.finEn = ahora + self.config.duracion.Pasarela
			else
				empezarResultados(self, ahora)
			end
		end
	end
end

-- Aplica como máximo un cambio de fase o de persona.
function Ronda.avanzar(self: Ronda, ahora: number)
	if self.fase == "Espera" then
		if #self.jugadores >= self.config.minJugadores then
			empezarTema(self, ahora)
		end
		return
	end
	if ahora < self.finEn then
		return
	end

	if self.fase == "Tema" then
		self.fase = "Vestirse"
		self.finEn = ahora + self.config.duracion.Vestirse
	elseif self.fase == "Vestirse" then
		empezarPasarela(self, ahora)
	elseif self.fase == "Pasarela" then
		if self.indice < #self.orden then
			self.indice += 1
			self.finEn = ahora + self.config.duracion.Pasarela
		else
			empezarResultados(self, ahora)
		end
	elseif #self.jugadores >= self.config.minJugadores then
		empezarTema(self, ahora)
	else
		aEspera(self)
	end
end

function Ronda.compite(self: Ronda, id: number): boolean
	return table.find(self.competidores, id) ~= nil
end

function Ronda.calificar(self: Ronda, juez: number, objetivo: number, estrellas: any): boolean
	if objetivo ~= self:enPasarela() or not table.find(self.jugadores, juez) then
		return false
	end
	return self.puntuacion:calificar(juez, objetivo, estrellas)
end

-- Lo que el juez le dio a quien desfila ahora.
function Ronda.voto(self: Ronda, juez: number): number?
	local objetivo = self:enPasarela()
	return if objetivo then self.puntuacion:voto(juez, objetivo) else nil
end

function Ronda.estado(self: Ronda, ahora: number): Estado
	return {
		fase = self.fase,
		tema = self.tema,
		restante = if self.fase == "Espera" then 0 else math.max(0, self.finEn - ahora),
		enPasarela = self:enPasarela(),
		podio = if self.fase == "Resultados" then self.podio else nil,
	}
end

return Ronda
