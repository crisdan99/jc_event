-- JC New Year 2027: target date and time zone.
-- minetest.conf:  jc_new_year.target = 2027-01-01 00:00:00
--                 jc_new_year.utc_offset = -3
-- In game (priv server): /jcny_target and /jcny_timezone (saved, override the conf).
local event = jc_event.events["new_year_2027"]

local DEFAULT_TARGET = "2027-01-01 00:00:00"
local DEFAULT_END = "2027-01-03 00:00:00"

event.config = {}
local saved = event.storage.load("config", {})

-- Seconds since 1970 for a civil date, independent from the server time zone.
local function civil_to_epoch(y, m, d, hh, mm, ss)
    if m <= 2 then y = y - 1 end
    local era = math.floor(y / 400)
    local yoe = y - era * 400
    local doy = math.floor((153 * ((m + 9) % 12) + 2) / 5) + d - 1
    local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
    return (era * 146097 + doe - 719468) * 86400 + hh * 3600 + mm * 60 + ss
end

local function parse(text)
    local y, m, d, hh, mm, ss = tostring(text):match(
        "^(%d%d%d%d)%-(%d%d)%-(%d%d) (%d%d):(%d%d):(%d%d)$")
    if not y then return nil end
    y, m, d = tonumber(y), tonumber(m), tonumber(d)
    hh, mm, ss = tonumber(hh), tonumber(mm), tonumber(ss)
    if m < 1 or m > 12 or d < 1 or d > 31 or hh > 23 or mm > 59 or ss > 59 then return nil end
    return civil_to_epoch(y, m, d, hh, mm, ss)
end

-- Hours between the server's local clock and UTC.
local function server_offset()
    local now = os.time()
    local here, utc = os.date("*t", now), os.date("!*t", now)
    here.isdst, utc.isdst = false, false
    return os.difftime(os.time(here), os.time(utc)) / 3600
end

-- By default the server's own local time is used.
function event.config.get_offset()
    return tonumber(saved.utc_offset)
        or tonumber(core.settings:get("jc_new_year.utc_offset"))
        or server_offset()
end

function event.config.get_end_text()
    for _, text in ipairs({saved.finish or "",
            core.settings:get("jc_new_year.end") or ""}) do
        if parse(text) then return text end
    end
    return DEFAULT_END
end

function event.config.get_end()
    return parse(event.config.get_end_text()) - event.config.get_offset() * 3600
end

function event.config.set_end(text)
    if not parse(text) then return false, "Format: YYYY-MM-DD HH:MM:SS" end
    saved.finish = text
    return event.storage.save("config", saved)
end

function event.config.clock_text()
    return string.format("%02d:%02d:%02d", event.config.get_time())
end

function event.config.get_target_text()
    for _, text in ipairs({saved.target or "",
            core.settings:get("jc_new_year.target") or ""}) do
        if parse(text) then return text end
    end
    return DEFAULT_TARGET
end

-- Target as a UTC timestamp.
function event.config.get_target()
    return parse(event.config.get_target_text()) - event.config.get_offset() * 3600
end

function event.config.get_remaining()
    return event.config.get_target() - os.time()
end

-- Wall clock of the configured zone: hours, minutes, seconds.
function event.config.get_time()
    local t = (os.time() + math.floor(event.config.get_offset() * 3600)) % 86400
    return math.floor(t / 3600), math.floor(t / 60) % 60, t % 60
end

function event.config.countdown_text()
    local left = event.config.get_remaining()
    if left <= 0 then return "HAPPY 2027!" end
    local days = math.floor(left / 86400)
    local text = string.format("%02d:%02d:%02d", math.floor(left / 3600) % 24,
        math.floor(left / 60) % 60, left % 60)
    if days > 0 then text = days .. "d " .. text end
    return text .. " until 2027"
end

function event.config.set_target(text)
    if not parse(text) then return false, "Format: YYYY-MM-DD HH:MM:SS" end
    saved.target = text
    return event.storage.save("config", saved)
end

function event.config.set_offset(value)
    if value == "local" or value == "" then
        saved.utc_offset = nil
        return event.storage.save("config", saved)
    end
    local n = tonumber(value)
    if not n or n < -12 or n > 14 then return false, "The time zone must be between -12 and 14." end
    saved.utc_offset = n
    return event.storage.save("config", saved)
end
