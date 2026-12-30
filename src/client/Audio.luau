-- Звуки игры: один загруженный файл, каждый звук это отрезок в нём (SoundAtlas).
-- Ведёт себя как AudioStreamPlayer из Godot: громкость в дБ, pitch_scale, полифония
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")

local Mathx = require(script.Parent.Mathx)
local Config = require(script.Parent.Config)
local Atlas = require(script.Parent.SoundAtlas)
local Classic = require(script.Parent.SoundClassic)

-- в каком из двух файлов лежит звук: всё прежнее играется из прежнего файла, новое из нового
local function source(key: string)
	if Classic.regions[key] then
		return Classic
	end
	return Atlas
end

local S = Mathx.S

local Audio = { ok = false, listener = CFrame.identity }

local folder: Folder

function Audio.start()
	if Atlas.id == "" then
		warn("[SKULL DM] Sound is off: no uploaded sound file")
		return
	end
	folder = Instance.new("Folder")
	folder.Name = "SkullDMAudio"
	folder.Parent = SoundService
	Audio.ok = true
	-- качаем оба файла заранее, чтобы первый выстрел не был немым
	local probes = {}
	for _, id in { Classic.id, Atlas.id } do
		local probe = Instance.new("Sound")
		probe.SoundId = id
		probe.Parent = folder
		table.insert(probes, probe)
	end
	task.spawn(function()
		pcall(ContentProvider.PreloadAsync, ContentProvider, probes, function(_, status)
			if status ~= Enum.AssetFetchStatus.Success then
				warn("[SKULL DM] Sound file did not load: " .. tostring(status))
			end
		end)
	end)
end

local Player = {}
Player.__index = Player

-- stream: метка из Sounds; bus: "Weapon" | "Hits" | "Moves" | "UI"
function Audio.player(stream, volume_db: number, bus: string, polyphony: number?)
	return setmetatable({
		stream = stream, volume_db = volume_db, pitch_scale = 1,
		bus = bus, polyphony = polyphony or 1, voices = {}, playing = {}, last = 0,
	}, Player)
end

local VOLUME_KEY = { Weapon = "vol_weapon", Hits = "vol_hits", Moves = "vol_moves", UI = "vol_ui" }

-- Голоса по кругу: когда все заняты, обрывается самый старый.
-- У каждого файла свои голоса: менять SoundId на ходу значит ждать загрузки
local function take_voice(self, id: string)
	self.last = self.last % self.polyphony + 1
	local name = `{self.last}|{id}`
	local voice = self.voices[name]
	if not voice then
		local sound = Instance.new("Sound")
		sound.SoundId = id
		sound.PlaybackRegionsEnabled = true
		-- гаснет по расстоянию у нас самих, от Roblox нужна только сторона
		sound.RollOffMinDistance = 5000
		sound.RollOffMaxDistance = 10000
		if self.muffle then
			-- глушитель: тот же выстрел, но без верхов
			local eq = Instance.new("EqualizerSoundEffect")
			eq.HighGain, eq.MidGain, eq.LowGain = -30, -9, 3
			eq.Parent = sound
		end
		voice = { sound = sound }
		self.voices[name] = voice
	end
	-- в этом же слоте мог звучать голос другого файла
	local other = self.playing[self.last]
	if other and other ~= voice then
		other.sound:Stop()
	end
	self.playing[self.last] = voice
	return voice
end

-- at: место в метрах, тогда громкость зависит от расстояния и стороны
function Player:play(at: Vector3?, unit_size: number?, max_db: number?, max_distance: number?)
	if not Audio.ok then
		return
	end
	local file = source(self.stream.key)
	local list = file.regions[self.stream.key]
	if not list then
		return
	end
	local db = self.volume_db
	if at then
		local distance = (at - Audio.listener.Position).Magnitude
		db += 20 * math.log10((unit_size or 10) / math.max(distance, 0.1))
		db = math.min(db, max_db or 0)
		if max_distance then
			local fade = 1 - distance / max_distance
			if fade <= 0 then
				return
			end
			db += 20 * math.log10(fade)
		end
	end
	local voice = take_voice(self, file.id)
	local sound = voice.sound
	sound:Stop()
	if at then
		if not voice.place then
			voice.place = Instance.new("Attachment")
			voice.place.Parent = workspace.Terrain
		end
		voice.place.WorldPosition = at * S
		sound.Parent = voice.place
	else
		sound.Parent = folder
	end
	local region = list[(self.stream.variant - 1) % #list + 1]
	local range = NumberRange.new(region[1], region[1] + region[2])
	sound.PlaybackRegion = range
	sound.Looped = self.stream.loop
	if self.stream.loop then
		sound.LoopRegion = range
	end
	sound.PlaybackSpeed = self.pitch_scale
	sound.Volume = math.min(Mathx.db(db) * Config.values[VOLUME_KEY[self.bus]] * Config.values.vol_master, 10)
	sound:Play()
	return sound
end

-- громкость и высота уже звучащего: вой раскручивающихся стволов
function Player:tune(volume_db: number, pitch: number)
	local voice = self.playing[self.last]
	if voice then
		voice.sound.PlaybackSpeed = pitch
		voice.sound.Volume = math.min(Mathx.db(volume_db) * Config.values[VOLUME_KEY[self.bus]] * Config.values.vol_master, 10)
	end
end

function Player:stop()
	for _, voice in self.voices do
		voice.sound:Stop()
	end
end

return Audio
