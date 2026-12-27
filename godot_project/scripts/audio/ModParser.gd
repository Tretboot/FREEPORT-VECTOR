class_name ModParser
extends RefCounted
## Pure-GDScript ProTracker / Soundtracker `.mod` parser.
##
## Supports 4/6/8 channel ProTracker (`M.K.`, `M!K!`, `M&K!`, `FLT4`, `4CHN`, `6CHN`, `8CHN`,
## `OCTA`, `CD81`, `xxCH`, `xCHN`) and the legacy 15-sample Soundtracker layout.
##
## Pattern cells are packed into one int32 for fast GDScript access:
##   bits  0..11  period        (0 = no note)
##   bits 12..15  effect        (0..15)
##   bits 16..23  effect param  (0..255)
##   bits 24..28  sample number (0 = none, 1..31)
## A pattern is a PackedInt32Array of 64 * num_channels cells, index = row * num_channels + ch.
##
## Samples are Dictionaries (index 0 is an unused placeholder):
##   name, length (bytes), finetune (0..15 nibble), volume (0..64), repeat_offset (bytes),
##   repeat_length (bytes), looped (bool), pcm (PackedByteArray, raw signed 8-bit bytes).

const ROWS_PER_PATTERN := 64
const MAX_ORDERS := 128

var ok: bool = false
var error: String = ""
var source_path: String = ""
var file_name: String = ""
var title: String = ""
var signature: String = ""
var is_soundtracker: bool = false
var num_channels: int = 4
var song_length: int = 1
var restart_pos: int = 0
var orders: PackedInt32Array = PackedInt32Array()
var num_patterns: int = 0
var patterns: Array = []
var samples: Array = []
var byte_size: int = 0
var truncated: bool = false


## Reads and parses a file. Always returns an instance; check `ok` / `error`.
static func load_file(path: String, with_patterns: bool = true) -> ModParser:
	var parser := ModParser.new()
	parser.source_path = path
	parser.file_name = path.get_file()
	if not FileAccess.file_exists(path):
		parser.error = "file not found: " + path
		return parser
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		parser.error = "empty or unreadable file: " + path
		return parser
	parser.parse(bytes, with_patterns)
	return parser


static func from_bytes(bytes: PackedByteArray, with_patterns: bool = true) -> ModParser:
	var parser := ModParser.new()
	parser.parse(bytes, with_patterns)
	return parser


## Reads only the 20-byte song title of a file (cheap; used for track lists).
static func read_title(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var head := f.get_buffer(20)
	f.close()
	return _clean_text(head)


static func cell_period(cell: int) -> int:
	return cell & 0xFFF


static func cell_effect(cell: int) -> int:
	return (cell >> 12) & 0xF


static func cell_param(cell: int) -> int:
	return (cell >> 16) & 0xFF


static func cell_sample(cell: int) -> int:
	return (cell >> 24) & 0x1F


func get_cell(order_or_pattern: int, row: int, ch: int) -> int:
	if order_or_pattern < 0 or order_or_pattern >= patterns.size():
		return 0
	return (patterns[order_or_pattern] as PackedInt32Array)[row * num_channels + ch]


func pattern_at_order(order: int) -> int:
	if order < 0 or order >= orders.size():
		return 0
	return orders[order]


func get_info() -> Dictionary:
	var used := 0
	var pcm_bytes := 0
	for i in range(1, samples.size()):
		var s: Dictionary = samples[i]
		if int(s.get("length", 0)) > 2:
			used += 1
			pcm_bytes += int(s["length"])
	return {
		"title": title,
		"signature": signature,
		"channels": num_channels,
		"song_length": song_length,
		"patterns": num_patterns,
		"samples_used": used,
		"pcm_bytes": pcm_bytes,
		"soundtracker": is_soundtracker,
		"truncated": truncated,
	}


func parse(bytes: PackedByteArray, with_patterns: bool = true) -> bool:
	ok = false
	error = ""
	byte_size = bytes.size()
	if byte_size < 600:
		error = "file too small for a module"
		return false

	var sig := ""
	if byte_size >= 1084:
		sig = _ascii(bytes, 1080, 4)
	var chans := _channels_from_signature(sig)
	var n_samples := 31
	var header_end := 1084
	if chans > 0:
		signature = sig
	else:
		# Legacy 15-sample Soundtracker layout: song length byte at 470, orders at 472..599.
		var songlen_guess := int(bytes[470])
		if songlen_guess < 1 or songlen_guess > MAX_ORDERS:
			error = "unsupported signature '%s' and not a 15-sample module" % sig
			return false
		is_soundtracker = true
		signature = "ST15"
		n_samples = 15
		header_end = 600
		chans = 4
	num_channels = chans
	title = _clean_text(bytes.slice(0, 20))

	var len_off := 20 + n_samples * 30
	song_length = clampi(int(bytes[len_off]), 1, MAX_ORDERS)
	restart_pos = int(bytes[len_off + 1])
	if restart_pos >= song_length:
		restart_pos = 0
	orders = PackedInt32Array()
	orders.resize(MAX_ORDERS)
	var max_order := 0
	for i in MAX_ORDERS:
		var o := int(bytes[len_off + 2 + i]) & 0x7F
		orders[i] = o
		max_order = maxi(max_order, o)
	num_patterns = max_order + 1

	var pat_bytes := ROWS_PER_PATTERN * num_channels * 4
	var pcm_off := header_end + num_patterns * pat_bytes
	patterns = []
	if with_patterns:
		for p in num_patterns:
			var base := header_end + p * pat_bytes
			var cells := PackedInt32Array()
			cells.resize(ROWS_PER_PATTERN * num_channels)
			if base + pat_bytes <= byte_size:
				var ci := 0
				var o := base
				while ci < cells.size():
					var b0 := int(bytes[o])
					var b1 := int(bytes[o + 1])
					var b2 := int(bytes[o + 2])
					var b3 := int(bytes[o + 3])
					var smp := (b0 & 0xF0) | (b2 >> 4)
					if smp > 31:
						smp = 0
					var per := ((b0 & 0x0F) << 8) | b1
					cells[ci] = per | ((b2 & 0x0F) << 12) | (b3 << 16) | (smp << 24)
					ci += 1
					o += 4
			else:
				truncated = true
			patterns.append(cells)

	# Sample headers + PCM data
	samples = []
	var empty := _make_sample()
	samples.append(empty)
	for i in range(1, 32):
		if i > n_samples:
			samples.append(_make_sample())
			continue
		var h := 20 + (i - 1) * 30
		var smp_len := ((int(bytes[h + 22]) << 8) | int(bytes[h + 23])) * 2
		var rep_off := ((int(bytes[h + 26]) << 8) | int(bytes[h + 27])) * 2
		var rep_len := ((int(bytes[h + 28]) << 8) | int(bytes[h + 29])) * 2
		var s := _make_sample()
		s["name"] = _clean_text(bytes.slice(h, h + 22))
		s["finetune"] = int(bytes[h + 24]) & 0x0F
		s["volume"] = mini(int(bytes[h + 25]), 64)
		var avail := maxi(0, mini(smp_len, byte_size - pcm_off))
		if avail < smp_len:
			truncated = true
		s["length"] = avail
		if avail > 0:
			s["pcm"] = bytes.slice(pcm_off, pcm_off + avail)
		pcm_off += smp_len
		if rep_off >= avail or rep_len <= 2:
			rep_off = 0
			rep_len = 0
		elif rep_off + rep_len > avail:
			rep_len = avail - rep_off
		if rep_len <= 2:
			rep_off = 0
			rep_len = 0
		s["repeat_offset"] = rep_off
		s["repeat_length"] = rep_len
		s["looped"] = rep_len > 2
		samples.append(s)

	if with_patterns and patterns.is_empty():
		error = "no pattern data"
		return false
	ok = true
	return true


func _make_sample() -> Dictionary:
	return {
		"name": "",
		"length": 0,
		"finetune": 0,
		"volume": 0,
		"repeat_offset": 0,
		"repeat_length": 0,
		"looped": false,
		"pcm": PackedByteArray(),
	}


static func _channels_from_signature(sig: String) -> int:
	match sig:
		"M.K.", "M!K!", "M&K!", "FLT4", "4CHN", "N.T.":
			return 4
		"6CHN":
			return 6
		"8CHN", "OCTA", "CD81", "OKTA":
			return 8
	if sig.length() == 4:
		if sig.substr(2, 2) == "CH" and sig.substr(0, 2).is_valid_int():
			var n := sig.substr(0, 2).to_int()
			if n >= 2 and n <= 32:
				return n
		if sig.substr(1, 3) == "CHN" and sig.substr(0, 1).is_valid_int():
			var m := sig.substr(0, 1).to_int()
			if m >= 2 and m <= 9:
				return m
	return 0


static func _ascii(bytes: PackedByteArray, offset: int, count: int) -> String:
	var s := ""
	for i in count:
		var b := int(bytes[offset + i])
		s += char(b) if b >= 32 and b < 127 else "?"
	return s


static func _clean_text(raw: PackedByteArray) -> String:
	var s := ""
	for i in raw.size():
		var b := int(raw[i])
		if b == 0:
			break
		s += char(b) if b >= 32 and b < 127 else " "
	return s.strip_edges()
